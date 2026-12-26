import 'dart:async';
import 'dart:convert';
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

/// Manages Firebase Auth (Google Sign-In), Cloud Firestore cross-device save
/// (`technicians/{uid}`), and PII-free Global ENP Leaderboard (`leaderboard/{uid}`)
/// on the named Firestore database `neuropulse-lab-db`.
class FirebaseCloudService extends ChangeNotifier {
  FirebaseCloudService._();
  static final FirebaseCloudService instance = FirebaseCloudService._();

  bool _initialized = false;
  bool _busy = false;
  DateTime? _lastSyncedAt;
  String? _lastError;
  User? _currentUser;
  StreamSubscription<User?>? _authSub;

  bool get isInitialized => _initialized;
  bool get isBusy => _busy;
  bool get isSignedIn => _initialized && _currentUser != null;
  User? get currentUser => _currentUser;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastError => _lastError;

  String get technicianDisplayName =>
      sanitizeDisplayName(_currentUser?.displayName, maxLength: 40);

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
    final runes = clean.runes;
    if (runes.length > maxLength) {
      return String.fromCharCodes(runes.take(maxLength)).trim();
    }
    return clean;
  }

  GameState? _attachedGameState;
  String? _pulledUid;
  bool _signInActive = false;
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
        } else if (user.uid != prevUid &&
            !_signInActive &&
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

  /// Signs in with Google via Firebase Auth (popup on Web, native Chrome Custom
  /// Tabs OAuth flow on Android/iOS — zero debug SHA-1 friction).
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
      if (kIsWeb) {
        cred = await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        cred = await FirebaseAuth.instance.signInWithProvider(provider);
      }
      _currentUser = cred.user;
      if (_currentUser != null) {
        final pullOutcome = await _pullCloudProgressDetailed(gameState);
        // Only push local state if pull succeeded (merged or confirmed no doc) — never overwrite on read error
        if (pullOutcome != _CloudPullOutcome.error) {
          await syncProgressToCloud(gameState);
        }
      }
      return _currentUser != null;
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
      displayName: sanitizeDisplayName(user.displayName, maxLength: 60),
      updatedAtValue: FieldValue.serverTimestamp(),
    );

    final lbPayload = gameState.toLeaderboardCloudPayload(
      uid: user.uid,
      displayName: sanitizeDisplayName(user.displayName, maxLength: 40),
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

  /// Permanently deletes the signed-in user's cloud save and leaderboard row
  /// (GDPR Art. 17 / CCPA / 6698 KVKK Md. 11 right to erasure).
  /// Returns true if no cloud account is signed in or deletion succeeded.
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

    if (ok) {
      _pulledUid = null;
      _lastSyncedAt = null;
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
