import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'ledger_db.dart';

class AuthAccount {
  const AuthAccount({
    required this.uid,
    required this.email,
    required this.displayName,
  });

  final String uid;
  final String email;
  final String displayName;
}

abstract interface class CloudGateway {
  bool get isConfigured;
  String? get configNote;
  AuthAccount? get currentAccount;
  Stream<AuthAccount?> get accountChanges;

  Future<void> init();
  Future<AuthAccount> register({
    required String name,
    required String email,
    required String password,
  });
  Future<AuthAccount> signIn({
    required String email,
    required String password,
  });
  Future<void> signOut();
  Future<void> syncDelta(LedgerDatabase db, String uid);
}

class FirebaseCloudGateway implements CloudGateway {
  bool _configured = false;
  String? _configNote;
  final StreamController<AuthAccount?> _accountCtrl =
      StreamController<AuthAccount?>.broadcast();
  StreamSubscription<User?>? _authSub;

  @override
  bool get isConfigured => _configured;

  @override
  String? get configNote => _configNote;

  @override
  AuthAccount? get currentAccount {
    if (!_configured) return null;
    final u = FirebaseAuth.instance.currentUser;
    return u == null ? null : _mapUser(u);
  }

  @override
  Stream<AuthAccount?> get accountChanges => _accountCtrl.stream;

  @override
  Future<void> init() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _configured = true;
      _configNote = null;
      _authSub?.cancel();
      _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
        _accountCtrl.add(user == null ? null : _mapUser(user));
      });
    } catch (_) {
      // Allows full local-first operation before flutterfire configure is run.
      _configured = false;
      _configNote =
          'Konfigurasi Firebase belum ditemukan di paket aplikasi ini. '
          'Tambahkan google-services.json (Android) dan GoogleService-Info.plist (iOS) '
          'atau jalankan flutterfire configure untuk mengaktifkan login serta sinkronisasi cloud.';
    }
  }

  @override
  Future<AuthAccount> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _ensureConfigured();
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;
      if (name.trim().isNotEmpty) {
        await user.updateDisplayName(name.trim());
      }
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {
          'id': user.uid,
          'email': email.trim(),
          'name': name.trim(),
          'created_at': DateTime.now().millisecondsSinceEpoch,
        },
        SetOptions(merge: true),
      );
      final account = AuthAccount(
        uid: user.uid,
        email: user.email ?? email.trim(),
        displayName: name.trim(),
      );
      _accountCtrl.add(account);
      return account;
    } on FirebaseAuthException catch (e) {
      throw StateError(_readableAuthError(e));
    }
  }

  @override
  Future<AuthAccount> signIn({
    required String email,
    required String password,
  }) async {
    _ensureConfigured();
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final account = _mapUser(cred.user!);
      _accountCtrl.add(account);
      return account;
    } on FirebaseAuthException catch (e) {
      throw StateError(_readableAuthError(e));
    }
  }

  @override
  Future<void> signOut() async {
    if (!_configured) return;
    await FirebaseAuth.instance.signOut();
    _accountCtrl.add(null);
  }

  @override
  Future<void> syncDelta(LedgerDatabase db, String uid) async {
    _ensureConfigured();
    final firestore = FirebaseFirestore.instance;
    final userDoc = firestore.collection('users').doc(uid);

    final outbox = await db.listOutbox();
    for (final item in outbox) {
      final raw = await db.getRawById(item.entityTable, item.entityId);
      if (raw == null) {
        await db.removeOutboxEntry(
          item.entityTable,
          item.entityId,
          item.updatedAt,
        );
        continue;
      }
      final payload = Map<String, Object?>.from(raw)..['user_id'] = uid;
      await userDoc
          .collection(item.entityTable)
          .doc(item.entityId)
          .set(payload, SetOptions(merge: true));
      await db.removeOutboxEntry(
        item.entityTable,
        item.entityId,
        item.updatedAt,
      );
    }

    final syncPrefKey = 'last_sync_$uid';
    final lastSyncRaw = await db.getPref(syncPrefKey);
    final lastSync = int.tryParse(lastSyncRaw ?? '0') ?? 0;
    var maxObserved = lastSync;

    for (final table in const [
      LedgerDatabase.tableWallets,
      LedgerDatabase.tableCategories,
      LedgerDatabase.tableTransactions,
      LedgerDatabase.tableBudgets,
    ]) {
      final snap = await userDoc
          .collection(table)
          .where('updated_at', isGreaterThan: lastSync)
          .get();
      for (final doc in snap.docs) {
        final data = Map<String, Object?>.from(doc.data());
        data['id'] = doc.id;
        data['user_id'] = uid;
        await db.applyRemoteRow(table, data);
        final updated = (data['updated_at'] as num?)?.toInt() ?? 0;
        if (updated > maxObserved) {
          maxObserved = updated;
        }
      }
    }

    await db.setPref(syncPrefKey, maxObserved.toString());
  }

  void _ensureConfigured() {
    if (!_configured) {
      throw StateError(
        _configNote ?? 'Firebase belum dikonfigurasi pada perangkat ini.',
      );
    }
  }

  static AuthAccount _mapUser(User u) {
    final name = (u.displayName ?? '').trim();
    final email = (u.email ?? '').trim();
    return AuthAccount(
      uid: u.uid,
      email: email,
      displayName: name.isNotEmpty ? name : email.split('@').first,
    );
  }

  static String _readableAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-email' => 'Format alamat email tidak valid.',
      'user-disabled' => 'Akun ini telah dinonaktifkan.',
      'user-not-found' ||
      'invalid-credential' ||
      'wrong-password' =>
        'Email atau kata sandi tidak sesuai.',
      'email-already-in-use' => 'Email tersebut sudah terdaftar.',
      'weak-password' => 'Kata sandi minimal 6 karakter.',
      'network-request-failed' =>
        'Tidak dapat terhubung ke jaringan. Periksa koneksi internet Anda.',
      _ => e.message ?? 'Autentikasi gagal (${e.code}).',
    };
  }
}
