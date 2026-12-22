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
      displayName: (d['displayName'] as String?) ?? 'ENP Technician',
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
  /// Firestore or the public PII-free leaderboard.
  static String sanitizeDisplayName(String? raw, {int maxLength = 40}) {
    var clean = (raw ?? '').trim();
    if (clean.contains('@')) {
      clean = clean.split('@').first.trim();
    }
    clean = clean.replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) {
      return 'ENP Technician';
    }
    if (clean.length > maxLength) {
      return clean.substring(0, maxLength).trim();
    }
    return clean;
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
        _currentUser = user;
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
    if (!_initialized) {
      await initialize();
      if (!_initialized) return false;
    }

    _busy = true;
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
        await pullCloudProgress(gameState);
        await syncProgressToCloud(gameState);
      }
      return _currentUser != null;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('FirebaseCloudService.signInWithGoogle error: $e');
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    _busy = true;
    notifyListeners();
    try {
      await FirebaseAuth.instance.signOut();
      _currentUser = null;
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
    final user = _currentUser;
    if (!_initialized || user == null) return false;

    final path = 'technicians/${user.uid}';
    try {
      final snap = await _db.collection('technicians').doc(user.uid).get();
      if (snap.exists && snap.data() != null) {
        await gameState.mergeFromCloud(snap.data()!);
        _lastSyncedAt = DateTime.now();
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _logFirestoreError(e, FirestoreOperationType.get, path);
      return false;
    }
  }

  /// Writes both the private cloud save (`technicians/{uid}`) and the PII-free
  /// leaderboard entry (`leaderboard/{uid}`) strictly conforming to `firestore.rules`.
  Future<bool> syncProgressToCloud(GameState gameState) async {
    final user = _currentUser;
    if (!_initialized || user == null) return false;

    final techPath = 'technicians/${user.uid}';
    final lbPath = 'leaderboard/${user.uid}';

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
      await _db.collection('technicians').doc(user.uid).set(savePayload);
    } catch (e) {
      _logFirestoreError(e, FirestoreOperationType.write, techPath);
      return false;
    }

    try {
      await _db.collection('leaderboard').doc(user.uid).set(lbPayload);
      _lastSyncedAt = DateTime.now();
      _lastError = null;
      notifyListeners();
      return true;
    } catch (e) {
      _logFirestoreError(e, FirestoreOperationType.write, lbPath);
      return false;
    }
  }

  /// Permanently deletes the signed-in user's cloud save and leaderboard row
  /// (GDPR Art. 17 / CCPA / 6698 KVKK Md. 11 right to erasure).
  Future<bool> deleteCloudUserData() async {
    final user = _currentUser;
    if (!_initialized || user == null) return false;

    bool ok = true;
    try {
      await _db.collection('technicians').doc(user.uid).delete();
    } catch (e) {
      ok = false;
      _logFirestoreError(
          e, FirestoreOperationType.delete, 'technicians/${user.uid}');
    }

    try {
      await _db.collection('leaderboard').doc(user.uid).delete();
    } catch (e) {
      ok = false;
      _logFirestoreError(
          e, FirestoreOperationType.delete, 'leaderboard/${user.uid}');
    }

    if (ok) {
      _lastSyncedAt = null;
      notifyListeners();
    }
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
