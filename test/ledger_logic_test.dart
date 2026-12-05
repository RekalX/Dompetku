import 'package:dompetku/backup_service.dart';
import 'package:dompetku/calc_evaluator.dart';
import 'package:dompetku/ledger_db.dart';
import 'package:dompetku/models/ledger_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('CalcPadState integer evaluator', () {
    test('evaluates chained addition and subtraction without floats', () {
      var pad = const CalcPadState();
      pad = pad
          .appendDigits('15')
          .appendDigits('000')
          .appendOperator('+')
          .appendDigits('3')
          .appendDigits('000')
          .appendOperator('-')
          .appendDigits('2500');
      expect(pad.formattedExpression(), '15.000 + 3.000 - 2.500');
      expect(pad.evaluate(), 15500);
      expect(pad.commitEquals().expression, '15500');
    });

    test('clamps negative results to zero and replaces trailing operator', () {
      final pad = const CalcPadState()
          .appendDigits('1000')
          .appendOperator('+')
          .appendOperator('-')
          .appendDigits('5000');
      expect(pad.evaluate(), 0);
    });
  });

  group('LedgerDatabase & LedgerCalculator financial invariants', () {
    late LedgerDatabase db;

    setUp(() async {
      db = await LedgerDatabase.open(
        factoryOverride: databaseFactoryFfi,
        pathOverride: inMemoryDatabasePath,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('seeds default wallet at Rp 0 and 15 default categories', () async {
      final wallets = await db.listWallets();
      final categories = await db.listCategories();
      expect(wallets.length, 1);
      expect(wallets.first.initialBalance, 0);
      expect(categories.length, 15);
    });

    test('computes wallet balances, transfer fees, cashflow, and exclusions',
        () async {
      const bank = Wallet(
        id: 'w-bank',
        userId: 'local',
        name: 'BCA',
        type: WalletType.bank,
        initialBalance: 1000000,
        colorHex: '#1D4ED8',
        iconKey: 'bank',
        includeInTotal: true,
        isArchived: false,
        updatedAt: 10,
      );
      const vault = Wallet(
        id: 'w-vault',
        userId: 'local',
        name: 'Dana Darurat',
        type: WalletType.bank,
        initialBalance: 5000000,
        colorHex: '#0F766E',
        iconKey: 'bank',
        includeInTotal: false,
        isArchived: false,
        updatedAt: 10,
      );
      await db.upsertWallet(bank);
      await db.upsertWallet(vault);

      final dec2026 = DateTime(2026, 12, 5, 12, 0).millisecondsSinceEpoch;

      await db.upsertTransaction(
        LedgerTx(
          id: 'tx-inc',
          userId: 'local',
          txType: TxType.income,
          amount: 500000,
          feeAmount: 0,
          walletId: 'w-bank',
          categoryId: 'cat-inc-salary',
          occurredAt: dec2026,
          note: 'Bonus proyek',
          updatedAt: 20,
        ),
      );

      await db.upsertTransaction(
        LedgerTx(
          id: 'tx-exp',
          userId: 'local',
          txType: TxType.expense,
          amount: 45000,
          feeAmount: 0,
          walletId: 'default-wallet-cash',
          categoryId: 'cat-exp-food',
          occurredAt: dec2026,
          note: 'Makan siang',
          updatedAt: 21,
        ),
      );

      await db.upsertTransaction(
        LedgerTx(
          id: 'tx-trf',
          userId: 'local',
          txType: TxType.transfer,
          amount: 200000,
          feeAmount: 2500,
          walletId: 'w-bank',
          targetWalletId: 'default-wallet-cash',
          occurredAt: dec2026,
          note: 'Tarik tunai ATM',
          updatedAt: 22,
        ),
      );

      expect(
        () => db.upsertTransaction(
          LedgerTx(
            id: 'tx-invalid',
            userId: 'local',
            txType: TxType.transfer,
            amount: 10000,
            feeAmount: 0,
            walletId: 'w-bank',
            targetWalletId: 'w-bank',
            occurredAt: dec2026,
            note: 'Sama',
            updatedAt: 23,
          ),
        ),
        throwsArgumentError,
      );

      final wallets = await db.listWallets();
      final txs = await db.listTransactions();
      final balances = LedgerCalculator.computeWalletBalances(
        wallets: wallets,
        activeTransactions: txs,
      );

      // BCA: 1.000.000 + 500.000 - 200.000 - 2.500 = 1.297.500
      expect(balances['w-bank'], 1297500);
      // Cash: 0 - 45.000 + 200.000 = 155.000
      expect(balances['default-wallet-cash'], 155000);
      // Vault excluded from net balance
      final net = LedgerCalculator.computeNetBalance(
        wallets: wallets,
        balances: balances,
      );
      expect(net, 1297500 + 155000);

      // Transfer must not pollute monthly income or expense
      final cf = LedgerCalculator.computeMonthlyCashflow(
        activeTransactions: txs,
        yearMonth: '2026-12',
      );
      expect(cf.income, 500000);
      expect(cf.expense, 45000);
      expect(cf.net, 455000);
    });

    test('computes budget thresholds, copies previous month, and round-trips JSON/CSV',
        () async {
      await db.saveBudgetRule(
        userId: 'local',
        categoryId: 'cat-exp-food',
        yearMonth: '2026-11',
        limitAmount: 100000,
        nowEpoch: 100,
      );
      final copied = await db.copyBudgetsFromMonth(
        userId: 'local',
        fromYearMonth: '2026-11',
        toYearMonth: '2026-12',
        nowEpoch: 200,
      );
      expect(copied, 1);

      final dec2026 = DateTime(2026, 12, 10).millisecondsSinceEpoch;
      await db.upsertTransaction(
        LedgerTx(
          id: 'tx-1',
          userId: 'local',
          txType: TxType.expense,
          amount: 80000,
          feeAmount: 0,
          walletId: 'default-wallet-cash',
          categoryId: 'cat-exp-food',
          occurredAt: dec2026,
          note: 'Kopi, roti',
          updatedAt: 210,
        ),
      );

      final cats = {
        for (final c in await db.listCategories()) c.id: c,
      };
      var progress = LedgerCalculator.computeBudgetProgress(
        rules: await db.listBudgets(),
        activeTransactions: await db.listTransactions(),
        categoryMap: cats,
        yearMonth: '2026-12',
      );
      expect(progress.single.level, BudgetLevel.warning);
      expect(progress.single.percent, 80);

      await db.upsertTransaction(
        LedgerTx(
          id: 'tx-2',
          userId: 'local',
          txType: TxType.expense,
          amount: 35000,
          feeAmount: 0,
          walletId: 'default-wallet-cash',
          categoryId: 'cat-exp-food',
          occurredAt: dec2026,
          note: 'Makan malam',
          updatedAt: 220,
        ),
      );

      progress = LedgerCalculator.computeBudgetProgress(
        rules: await db.listBudgets(),
        activeTransactions: await db.listTransactions(),
        categoryMap: cats,
        yearMonth: '2026-12',
      );
      expect(progress.single.level, BudgetLevel.exceeded);
      expect(progress.single.overAmount, 15000);

      final walletsMap = {
        for (final w in await db.listWallets()) w.id: w,
      };
      final csv = BackupService.buildTransactionsCsv(
        transactions: await db.listTransactions(),
        walletMap: walletsMap,
        categoryMap: cats,
      );
      expect(csv, contains('"Kopi, roti"'));

      final backupJson = BackupService.encodeBackupJson(
        await db.exportFullBackupMap(),
      );
      final db2 = await LedgerDatabase.open(
        factoryOverride: databaseFactoryFfi,
        pathOverride: inMemoryDatabasePath,
      );
      final restored = await db2.importFullBackupMap(
        BackupService.decodeBackupJson(backupJson),
        activeUserId: 'user-xyz',
      );
      expect(restored.transactions, 2);
      expect((await db2.listTransactions()).first.userId, 'user-xyz');
      await db2.close();
    });
  });
}
