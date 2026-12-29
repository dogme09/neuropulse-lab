import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';
import '../state/game_state.dart';

enum FirestoreOperationType {
  create,
  update,
  delete,
  list,
  get,
  write,
}

enum _CloudPullOutcome { merged, noDoc, error }

class LeaderboardEntry {
  final String uid;
  final String displayName;
  final int rankIndex;
  final int totalXp;
  final int bestBlitzScore;
  final int accuracyPct;

  const LeaderboardEntry({
    required this.uid,
    required this.displayName,
    required this.rankIndex,
    required this.totalXp,
    required this.bestBlitzScore,
    required this.accuracyPct,
  });

  factory LeaderboardEntry.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    return LeaderboardEntry(
      uid: (d['uid'] as String?) ?? doc.id,
      displayName: FirebaseCloudService.sanitizeDisplayName(
        d['displayName'] as String?,
        maxLength: 40,
      ),
      rankIndex: ((d['rankIndex'] as num?)?.toInt() ?? 0).clamp(0, 4),
      totalXp: ((d['totalXp'] as num?)?.toInt() ?? 0).clamp(0, 10000000),
      bestBlitzScore:
          ((d['bestBlitzScore'] as num?)?.toInt() ?? 0).clamp(0, 100000),
      accuracyPct: ((d['accuracyPct'] as num?)?.toInt() ?? 0).clamp(0, 100),
    );
  }
}

/// Manages Firebase Auth (automatic pseudonymous Guest sessions + optional Google
/// Sign-In upgrade), Cloud Firestore cross-device save (`technicians/{uid}`),
/// PII-free Global ENP Leaderboard (`leaderboard/{uid}`), and append-only
/// learning activity telemetry (`activity_logs/{eventId}`) on the named
/// Firestore database `neuropulse-lab-db`.
class FirebaseCloudService extends ChangeNotifier {
  FirebaseCloudService._();
  static final FirebaseCloudService instance = FirebaseCloudService._();

  static const String appVersion = '4.1.0';

  bool _initialized = false;
  bool _busy = false;
  DateTime? _lastSyncedAt;
  String? _lastError;
  User? _currentUser;
  StreamSubscription<User?>? _authSub;

  bool get isInitialized => _initialized;
  bool get isBusy => _busy;

  /// True whenever Firebase Auth holds any live session (Google OR Guest).
  bool get hasCloudSession => _initialized && _currentUser != null;

  /// True when the active cloud session is a pseudonymous Firebase Guest.
  bool get isGuestSession => hasCloudSession && _currentUser!.isAnonymous;

  /// True only when the user has linked / signed in with a full Google account.
  bool get isSignedIn => hasCloudSession && !_currentUser!.isAnonymous;

  User? get currentUser => _currentUser;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastError => _lastError;

  String get technicianDisplayName => displayNameForUser(
        _currentUser,
        customNickname: _attachedGameState?.customNickname,
        maxLength: 40,
      );

  /// Returns a strictly PII-free display label for either Google or Guest users,
  /// preferring the technician's chosen custom callsign when set.
  static String displayNameForUser(
    User? user, {
    String? customNickname,
    int maxLength = 40,
  }) {
    final nick = (customNickname ?? '').trim();
    if (nick.isNotEmpty) {
      return sanitizeDisplayName(nick, maxLength: maxLength);
    }
    if (user == null) return 'ENP Technician';
    if (user.isAnonymous) {
      final tag = user.uid.substring(0, min(4, user.uid.length)).toUpperCase();
      return 'Guest-$tag';
    }
    return sanitizeDisplayName(user.displayName, maxLength: maxLength);
  }

  /// Sanitizes display name so raw emails or oversized strings never enter
  /// Firestore or the public PII-free leaderboard (UTF-16 surrogate-safe).
  static String sanitizeDisplayName(String? raw, {int maxLength = 40}) {
    var clean = (raw ?? '').trim();
    if (clean.contains('@')) {
      clean = clean.split('@').first.trim();
    }
    clean = clean.replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) {
      return 'ENP Technician';
    }
    return _truncateRunes(clean, maxLength);
  }

  static String _truncateRunes(String input, int maxLength) {
    final clean = input.trim();
    final runes = clean.runes;
    if (runes.length > maxLength) {
      return String.fromCharCodes(runes.take(maxLength)).trim();
    }
    return clean;
  }

  static String get currentPlatformTag {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return 'other';
    }
  }

  /// Builds a schema-valid, strictly PII-free `activity_logs` document payload
  /// matching `firestore.rules` (`isValidActivityLog`).
  static Map<String, dynamic> buildActivityLogPayload({
    required String uid,
    required String displayName,
    required bool isAnonymous,
    required String eventType,
    required String module,
    required Object createdAtValue,
    required int totalXp,
    required String languageCode,
    String detail = '',
    int score = 0,
    int total = 0,
    int xpEarned = 0,
    String? platform,
    String version = appVersion,
  }) {
    final safeEvent = _truncateRunes(
      eventType.isEmpty ? 'activity' : eventType,
      40,
    );
    final safeModule = _truncateRunes(
      module.isEmpty ? 'general' : module,
      40,
    );
    final safeDetail = _truncateRunes(detail, 120);
    final safeScore = score.clamp(0, 100000);
    final safeTotal = total.clamp(0, 100000);
    final safeAcc = safeTotal > 0
        ? ((safeScore / safeTotal) * 100).round().clamp(0, 100)
        : 0;
    final safeLang = RegExp(r'^[a-z]{2,5}$').hasMatch(languageCode)
        ? languageCode
        : 'en';
    final rawPlat = platform ?? currentPlatformTag;
    final safePlatform =
        const {'web', 'android', 'ios', 'other'}.contains(rawPlat)
            ? rawPlat
            : 'other';
    final safeVersion = _truncateRunes(
      version.isEmpty ? appVersion : version,
      20,
    );

    return {
      'uid': _truncateRunes(uid, 128),
      'displayName': sanitizeDisplayName(displayName, maxLength: 40),
      'authType': isAnonymous ? 'guest' : 'google',
      'eventType': safeEvent.isEmpty ? 'activity' : safeEvent,
      'module': safeModule.isEmpty ? 'general' : safeModule,
      'detail': safeDetail,
      'score': safeScore,
      'total': safeTotal,
      'accuracyPct': safeAcc,
      'xpEarned': xpEarned.clamp(0, 100000),
      'totalXp': totalXp.clamp(0, 10000000),
      'languageCode': safeLang,
      'platform': safePlatform,
      'appVersion': safeVersion.isEmpty ? appVersion : safeVersion,
      'createdAt': createdAtValue,
    };
  }

  GameState? _attachedGameState;
  String? _pulledUid;
  bool _signInActive = false;
  bool _sessionLogged = false;
  Future<bool>? _anonInFlight;
  Future<_CloudPullOutcome>? _pullInFlight;
  String? _pullInFlightUid;
  bool _syncInFlight = false;
  bool _syncPending = false;
  Completer<bool>? _syncCompleter;
  int _syncGen = 0;

  void attachGameState(GameState gameState) {
    _attachedGameState = gameState;
  }

  FirebaseFirestore get _db => FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: DefaultFirebaseOptions.firestoreDatabaseId,
      );

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
      _currentUser = FirebaseAuth.instance.currentUser;
      _authSub?.cancel();
      _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
        final prevUid = _currentUser?.uid;
        _currentUser = user;
        if (user == null) {
          _syncGen++;
          _pulledUid = null;
          _syncPending = false;
          _sessionLogged = false;
        } else if (user.uid != prevUid &&
            !_signInActive &&
            _anonInFlight == null &&
            _attachedGameState != null) {
          // Pull & merge cloud state whenever auth restores asynchronously (e.g. Web)
          unawaited(pullCloudProgress(_attachedGameState!));
        }
        notifyListeners();
      });
      notifyListeners();
    } catch (e) {
      _initialized = false;
      _lastError = e.toString();
      debugPrint('FirebaseCloudService.initialize skipped/failed: $e');
    }
  }

  /// Ensures a silent pseudonymous Firebase Guest session exists once the user
  /// has accepted the legal onboarding gate, so Firestore (`technicians`,
  /// `leaderboard`, and `activity_logs`) populates automatically even before
  /// the technician optionally links a Google account.
  Future<bool> ensureAnonymousSession(GameState gameState) async {
    _attachedGameState = gameState;
    if (!_initialized || !gameState.legalAccepted) return false;

    if (_currentUser != null) {
      if (!_sessionLogged) {
        _sessionLogged = true;
        unawaited(syncProgressToCloud(gameState));
        unawaited(
          logActivityEvent(
            gameState: gameState,
            eventType: 'app_open',
            module: 'app',
            detail: _currentUser!.isAnonymous ? 'guest_resume' : 'google_resume',
          ),
        );
      }
      return true;
    }

    if (_anonInFlight != null) {
      return _anonInFlight!;
    }

    final future = _runAnonymousSignIn(gameState);
    _anonInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_anonInFlight, future)) {
        _anonInFlight = null;
      }
    }
  }

  Future<bool> _runAnonymousSignIn(GameState gameState) async {
    try {
      final cred = await FirebaseAuth.instance
          .signInAnonymously()
          .timeout(const Duration(seconds: 10));
      _currentUser = cred.user;
      if (_currentUser == null) return false;

      _sessionLogged = true;
      notifyListeners();

      // Sync profile & leaderboard immediately so Firestore is populated from session 1.
      await syncProgressToCloud(gameState);
      unawaited(
        logActivityEvent(
          gameState: gameState,
          eventType: 'app_open',
          module: 'app',
          detail: 'guest_new',
        ),
      );
      return true;
    } catch (e) {
      debugPrint('FirebaseCloudService.ensureAnonymousSession skipped: $e');
      return false;
    }
  }

  /// Signs in with Google via Firebase Auth (popup on Web, native Chrome Custom
  /// Tabs OAuth flow on Android/iOS — zero debug SHA-1 friction). If the user
  /// currently has a Guest session, upgrades/links it seamlessly when possible.
  Future<bool> signInWithGoogle(GameState gameState) async {
    _attachedGameState = gameState;
    if (!_initialized) {
      await initialize();
      if (!_initialized) return false;
    }

    _busy = true;
    _signInActive = true;
    _lastError = null;
    notifyListeners();

    try {
      final provider = GoogleAuthProvider()
        ..setCustomParameters({'prompt': 'select_account'});

      UserCredential cred;
      final existingUser = _currentUser;
      if (existingUser != null && existingUser.isAnonymous) {
        try {
          if (kIsWeb) {
            cred = await existingUser.linkWithPopup(provider);
          } else {
            cred = await existingUser.linkWithProvider(provider);
          }
        } catch (linkError) {
          // If the Google account already exists in Firebase Auth, sign in directly.
          debugPrint(
            'Anonymous-to-Google link fallback to direct sign-in: $linkError',
          );
          if (kIsWeb) {
            cred = await FirebaseAuth.instance.signInWithPopup(provider);
          } else {
            cred = await FirebaseAuth.instance.signInWithProvider(provider);
          }
        }
      } else {
        if (kIsWeb) {
          cred = await FirebaseAuth.instance.signInWithPopup(provider);
        } else {
          cred = await FirebaseAuth.instance.signInWithProvider(provider);
        }
      }

      _currentUser = cred.user;
      if (_currentUser != null) {
        _sessionLogged = true;
        final pullOutcome = await _pullCloudProgressDetailed(gameState);
        // Only push local state if pull succeeded (merged or confirmed no doc) — never overwrite on read error
        if (pullOutcome != _CloudPullOutcome.error) {
          await syncProgressToCloud(gameState);
        }
        unawaited(
          logActivityEvent(
            gameState: gameState,
            eventType: 'google_signin',
            module: 'account',
            detail: 'google_linked',
          ),
        );
      }
      return _currentUser != null && !_currentUser!.isAnonymous;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('FirebaseCloudService.signInWithGoogle error: $e');
      return false;
    } finally {
      _signInActive = false;
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    _busy = true;
    _syncGen++;
    _syncPending = false;
    notifyListeners();
    try {
      await FirebaseAuth.instance.signOut();
      _currentUser = null;
      _pulledUid = null;
      _lastSyncedAt = null;
      _lastError = null;
      _sessionLogged = false;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('FirebaseCloudService.signOut error: $e');
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Pulls the user's private cloud save from `technicians/{uid}` and merges
  /// higher progress into local [GameState] without discarding offline progress.
  Future<bool> pullCloudProgress(GameState gameState) async {
    final outcome = await _pullCloudProgressDetailed(gameState);
    return outcome == _CloudPullOutcome.merged;
  }

  Future<_CloudPullOutcome> _pullCloudProgressDetailed(
      GameState gameState) async {
    final user = _currentUser;
    if (!_initialized || user == null) return _CloudPullOutcome.error;

    if (_pullInFlight != null && _pullInFlightUid == user.uid) {
      return _pullInFlight!;
    }

    final gen = _syncGen;
    final uid = user.uid;
    final future = _runCloudPull(uid, gen, gameState);
    _pullInFlight = future;
    _pullInFlightUid = uid;
    try {
      return await future;
    } finally {
      if (identical(_pullInFlight, future)) {
        _pullInFlight = null;
        _pullInFlightUid = null;
      }
    }
  }

  Future<_CloudPullOutcome> _runCloudPull(
    String uid,
    int gen,
    GameState gameState,
  ) async {
    final path = 'technicians/$uid';
    try {
      final snap = await _db
          .collection('technicians')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 10));
      if (_syncGen != gen || _currentUser?.uid != uid) {
        return _CloudPullOutcome.error;
      }
      if (snap.exists && snap.data() != null) {
        await gameState.mergeFromCloud(snap.data()!);
        if (_syncGen != gen || _currentUser?.uid != uid) {
          return _CloudPullOutcome.error;
        }
        _pulledUid = uid;
        _lastSyncedAt = DateTime.now();
        notifyListeners();
        return _CloudPullOutcome.merged;
      }
      _pulledUid = uid;
      return _CloudPullOutcome.noDoc;
    } catch (e) {
      _logFirestoreError(e, FirestoreOperationType.get, path);
      return _CloudPullOutcome.error;
    }
  }

  /// Writes both the private cloud save (`technicians/{uid}`) and the PII-free
  /// leaderboard entry (`leaderboard/{uid}`) strictly conforming to `firestore.rules`.
  /// Serializes concurrent calls so rapid progress events never overwrite newer state.
  Future<bool> syncProgressToCloud(GameState gameState) async {
    final user = _currentUser;
    if (!_initialized || user == null) return false;

    if (_syncInFlight) {
      _syncPending = true;
      return _syncCompleter?.future ?? Future.value(false);
    }

    _syncInFlight = true;
    final completer = Completer<bool>();
    _syncCompleter = completer;
    final gen = _syncGen;
    bool lastOk = false;
    try {
      do {
        _syncPending = false;
        final activeUser = _currentUser;
        if (activeUser == null || _syncGen != gen) {
          lastOk = false;
          break;
        }

        // Guarantee we have pulled & merged existing cloud progress at least once for this UID
        if (_pulledUid != activeUser.uid) {
          final pull = await _pullCloudProgressDetailed(gameState);
          if (pull == _CloudPullOutcome.error || _syncGen != gen) {
            lastOk = false;
            break;
          }
        }

        if (_syncGen != gen || _currentUser?.uid != activeUser.uid) {
          lastOk = false;
          break;
        }

        lastOk = await _writeCloudDocs(activeUser, gameState, gen);
      } while (_syncPending && _syncGen == gen);
    } finally {
      _syncInFlight = false;
      if (!completer.isCompleted) {
        completer.complete(lastOk);
      }
      if (identical(_syncCompleter, completer)) {
        _syncCompleter = null;
      }
    }
    return lastOk;
  }

  Future<bool> _writeCloudDocs(
    User user,
    GameState gameState,
    int gen,
  ) async {
    final techPath = 'technicians/${user.uid}';
    final savePayload = gameState.toTechnicianCloudPayload(
      uid: user.uid,
      displayName: displayNameForUser(
        user,
        customNickname: gameState.customNickname,
        maxLength: 60,
      ),
      updatedAtValue: FieldValue.serverTimestamp(),
    );

    final lbPayload = gameState.toLeaderboardCloudPayload(
      uid: user.uid,
      displayName: displayNameForUser(
        user,
        customNickname: gameState.customNickname,
        maxLength: 40,
      ),
      updatedAtValue: FieldValue.serverTimestamp(),
    );

    try {
      final batch = _db.batch();
      batch.set(_db.collection('technicians').doc(user.uid), savePayload);
      batch.set(_db.collection('leaderboard').doc(user.uid), lbPayload);
      await batch.commit().timeout(const Duration(seconds: 10));
      if (_syncGen != gen || _currentUser?.uid != user.uid) {
        return false;
      }
      _lastSyncedAt = DateTime.now();
      _lastError = null;
      notifyListeners();
      return true;
    } catch (e) {
      _logFirestoreError(e, FirestoreOperationType.write, techPath);
      return false;
    }
  }

  /// Appends a single strictly PII-free learning event document into
  /// `activity_logs/{autoId}` so the developer can observe real gameplay
  /// sessions, modules played, accuracy, and XP in Firestore Console.
  /// Runs in a separate best-effort call so `technicians`/`leaderboard` writes
  /// never fail even before updated `firestore.rules` are published.
  Future<bool> logActivityEvent({
    required GameState gameState,
    required String eventType,
    required String module,
    String detail = '',
    int score = 0,
    int total = 0,
    int xpEarned = 0,
  }) async {
    if (!_initialized || !gameState.legalAccepted) return false;
    var user = _currentUser;
    if (user == null) {
      final ok = await ensureAnonymousSession(gameState);
      if (!ok) return false;
      user = _currentUser;
      if (user == null) return false;
    }

    final payload = buildActivityLogPayload(
      uid: user.uid,
      displayName: displayNameForUser(
        user,
        customNickname: gameState.customNickname,
        maxLength: 40,
      ),
      isAnonymous: user.isAnonymous,
      eventType: eventType,
      module: module,
      detail: detail,
      score: score,
      total: total,
      xpEarned: xpEarned,
      totalXp: gameState.totalXp,
      languageCode: gameState.languageCode,
      createdAtValue: FieldValue.serverTimestamp(),
    );

    try {
      await _db
          .collection('activity_logs')
          .add(payload)
          .timeout(const Duration(seconds: 8));
      return true;
    } catch (e) {
      debugPrint('FirebaseCloudService.logActivityEvent skipped: $e');
      return false;
    }
  }

  /// Permanently deletes the active user's cloud save, leaderboard row, and
  /// `activity_logs` records (GDPR Art. 17 / CCPA / 6698 KVKK Md. 11 right to erasure).
  /// Returns true if no cloud session is active or core deletion succeeded.
  Future<bool> deleteCloudUserData({bool signOutAfterDelete = false}) async {
    final user = _currentUser;
    if (!_initialized || user == null) return true;

    _busy = true;
    _syncGen++;
    _syncPending = false;
    notifyListeners();

    bool ok = true;
    try {
      final batch = _db.batch();
      batch.delete(_db.collection('technicians').doc(user.uid));
      batch.delete(_db.collection('leaderboard').doc(user.uid));
      await batch.commit().timeout(const Duration(seconds: 10));
    } catch (e) {
      ok = false;
      _logFirestoreError(
        e,
        FirestoreOperationType.delete,
        'technicians/${user.uid}',
      );
    }

    // Best-effort erasure of owner's activity_logs (does not block core erasure if rules not yet published)
    try {
      final snap = await _db
          .collection('activity_logs')
          .where('uid', isEqualTo: user.uid)
          .limit(200)
          .get()
          .timeout(const Duration(seconds: 10));
      if (snap.docs.isNotEmpty) {
        final logBatch = _db.batch();
        for (final doc in snap.docs) {
          logBatch.delete(doc.reference);
        }
        await logBatch.commit().timeout(const Duration(seconds: 10));
      }
    } catch (e) {
      debugPrint('FirebaseCloudService activity_logs delete skipped: $e');
    }

    if (ok) {
      _pulledUid = null;
      _lastSyncedAt = null;
      _sessionLogged = false;
      if (signOutAfterDelete) {
        try {
          await user.delete();
        } catch (_) {
          // If recent re-authentication is required for Auth deletion, fall back to signing out cleanly.
          try {
            await FirebaseAuth.instance.signOut();
          } catch (_) {}
        }
        _currentUser = null;
      }
    }

    _busy = false;
    notifyListeners();
    return ok;
  }

  /// Streams top technicians from `leaderboard` ordered by either Clinical XP
  /// or 90-second ICU Stat Blitz high score.
  Stream<List<LeaderboardEntry>> watchTopLeaderboard({
    required bool byBlitz,
    int limit = 25,
  }) {
    if (!_initialized || _currentUser == null) {
      return const Stream<List<LeaderboardEntry>>.empty();
    }
    final orderField = byBlitz ? 'bestBlitzScore' : 'totalXp';
    return _db
        .collection('leaderboard')
        .orderBy(orderField, descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs.map(LeaderboardEntry.fromDoc).toList(),
        );
  }

  void _logFirestoreError(
    Object error,
    FirestoreOperationType operationType,
    String path,
  ) {
    final user = _currentUser;
    final info = {
      'error': error.toString(),
      'operationType': operationType.name,
      'path': path,
      'authInfo': {
        'userId': user?.uid,
        'emailVerified': user?.emailVerified,
        'isAnonymous': user?.isAnonymous,
        'providerIds':
            user?.providerData.map((p) => p.providerId).toList() ?? [],
      },
    };
    _lastError = error.toString();
    debugPrint('Firestore Error: ${jsonEncode(info)}');
    notifyListeners();
  }
}
