import 'dart:async';

import 'package:dompetku/firebase_sync.dart';
import 'package:dompetku/ledger_controller.dart';
import 'package:dompetku/ledger_db.dart';
import 'package:dompetku/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _TestCloudGateway implements CloudGateway {
  AuthAccount? _account;
  final _ctrl = StreamController<AuthAccount?>.broadcast();
  int syncCalls = 0;

  @override
  bool get isConfigured => true;

  @override
  String? get configNote => null;

  @override
  AuthAccount? get currentAccount => _account;

  @override
  Stream<AuthAccount?> get accountChanges => _ctrl.stream;

  @override
  Future<void> init() async {}

  @override
  Future<AuthAccount> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _account = AuthAccount(uid: 'uid-1', email: email, displayName: name);
    _ctrl.add(_account);
    return _account!;
  }

  @override
  Future<AuthAccount> signIn({
    required String email,
    required String password,
  }) async {
    _account = AuthAccount(uid: 'uid-1', email: email, displayName: 'Pengguna');
    _ctrl.add(_account);
    return _account!;
  }

  @override
  Future<void> signOut() async {
    _account = null;
    _ctrl.add(null);
  }

  @override
  Future<void> syncDelta(LedgerDatabase db, String uid) async {
    syncCalls++;
    for (final entry in await db.listOutbox()) {
      await db.removeOutboxEntry(
        entry.entityTable,
        entry.entityId,
        entry.updatedAt,
      );
    }
  }
}

void main() {
  sqfliteFfiInit();

  testWidgets(
      'End-to-end click-through across Ringkasan, Quick Entry, Riwayat, Dompet, Anggaran, Akun, themes, and breakpoints',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = await LedgerDatabase.open(
      factoryOverride: databaseFactoryFfiNoIsolate,
      pathOverride: inMemoryDatabasePath,
    );
    addTearDown(db.close);

    final cloud = _TestCloudGateway();
    final ctrl = LedgerController(
      db: db,
      cloud: cloud,
      monitorConnectivity: false,
    );
    await ctrl.initialize();

    await tester.pumpWidget(DompetkuApp(controller: ctrl));
    await tester.pumpAndSettle();

    // 1. Verify local-first onboarding banner and empty state on Ringkasan.
    expect(find.text('Dompetku'), findsOneWidget);
    expect(
      find.text('Mulai langsung tanpa akun atau hubungkan ke cloud'),
      findsOneWidget,
    );
    await tester.tap(find.text('Lanjut tanpa akun'));
    await tester.pumpAndSettle();
    expect(
      find.text('Mulai langsung tanpa akun atau hubungkan ke cloud'),
      findsNothing,
    );
    await tester.scrollUntilVisible(
      find.text('Buku kas masih kosong'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Buku kas masih kosong'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, 1200));
    await tester.pumpAndSettle();

    // 2. Open Quick Entry sheet via primary 'Catat' button and compute 15000 + 5000.
    await tester.tap(find.text('Catat'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('1'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('000'));
    await tester.tap(find.text('+'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('000'));
    await tester.pump();

    expect(find.textContaining('= Rp 20.000'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Catatan singkat (opsional)'),
      'Nasi padang',
    );
    await tester.tap(find.text('Simpan transaksi'));
    await tester.pumpAndSettle();

    expect(find.text('-Rp 20.000'), findsWidgets);

    // 3. Toggle privacy mask and restore.
    await tester.tap(find.byTooltip('Sembunyikan nominal saldo'));
    await tester.pumpAndSettle();
    expect(find.text('Rp ••••••'), findsWidgets);
    await tester.tap(find.byTooltip('Tampilkan nominal saldo'));
    await tester.pumpAndSettle();

    // 4. Navigate to Riwayat, search, reset, delete, and Undo.
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nasi padang'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari catatan, kategori, atau nominal'),
      'tidak_ada_999',
    );
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada hasil yang cocok'), findsOneWidget);

    await tester.tap(find.text('Hapus semua filter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nasi padang'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('Transaksi dihapus.'), findsOneWidget);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nasi padang'), findsOneWidget);

    // 5. Navigate to Dompet and add a bank wallet.
    await tester.tap(find.text('Dompet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah dompet'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Nama dompet'),
      'BCA Utama',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Saldo awal (Rupiah bulat)'),
      '500000',
    );
    await tester.tap(find.text('Simpan dompet'));
    await tester.pumpAndSettle();
    expect(find.text('BCA Utama'), findsOneWidget);
    expect(find.text('Rp 500.000'), findsOneWidget);

    // 6. Navigate to Anggaran and set monthly budget of Rp 25.000 -> 80% Waspada.
    await tester.tap(find.text('Anggaran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Atur batas anggaran'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Batas pengeluaran bulanan (Rupiah)'),
      '25000',
    );
    await tester.tap(find.text('Simpan anggaran'));
    await tester.pumpAndSettle();
    expect(find.text('Waspada, 80%'), findsOneWidget);

    // 7. Navigate to Akun, switch Dark/Light themes, and sign in to Firebase gateway.
    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Terang'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    expect(ctrl.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Terang'));
    await tester.pumpAndSettle();
    expect(ctrl.themeMode, ThemeMode.light);

    await tester.drag(find.byType(ListView).first, const Offset(0, 1000));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Alamat email'),
      'rina@contoh.id',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Kata sandi'),
      'rahasia123',
    );
    await tester.tap(find.text('Masuk dan sinkronkan'));
    await tester.pumpAndSettle();
    expect(find.text('Tersinkron'), findsWidgets);
    expect(cloud.syncCalls, greaterThan(0));

    // 8. Verify wide tablet NavigationRail layout renders cleanly without overflow.
    await tester.binding.setSurfaceSize(const Size(960, 720));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
  });
}
