import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models/ledger_models.dart';

class SyncOutboxEntry {
  const SyncOutboxEntry({
    required this.entityTable,
    required this.entityId,
    required this.updatedAt,
  });

  final String entityTable;
  final String entityId;
  final int updatedAt;
}

class LedgerDatabase {
  LedgerDatabase._(this._db);

  final Database _db;

  static const String tableWallets = 'wallets';
  static const String tableCategories = 'categories';
  static const String tableTransactions = 'transactions';
  static const String tableBudgets = 'budgets';
  static const String tableOutbox = 'sync_outbox';
  static const String tablePrefs = 'app_prefs';

  static Future<LedgerDatabase> open({
    DatabaseFactory? factoryOverride,
    String? pathOverride,
  }) async {
    final factory = factoryOverride ?? databaseFactory;
    final dbPath = pathOverride ??
        p.join(await factory.getDatabasesPath(), 'dompetku_v1.db');
    final db = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await _createSchema(db);
          await _seedInitialDefaults(db);
        },
      ),
    );
    return LedgerDatabase._(db);
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE $tableWallets (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        initial_balance INTEGER NOT NULL,
        color_hex TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        include_in_total INTEGER NOT NULL DEFAULT 1,
        is_archived INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableCategories (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        tx_type TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableTransactions (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        tx_type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        fee_amount INTEGER NOT NULL DEFAULT 0,
        wallet_id TEXT NOT NULL,
        target_wallet_id TEXT,
        category_id TEXT,
        occurred_at INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_tx_occurred ON $tableTransactions (occurred_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_wallet ON $tableTransactions (wallet_id)',
    );

    await db.execute('''
      CREATE TABLE $tableBudgets (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        category_id TEXT NOT NULL,
        year_month TEXT NOT NULL,
        limit_amount INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER,
        UNIQUE(user_id, category_id, year_month)
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableOutbox (
        entity_table TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY (entity_table, entity_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE $tablePrefs (
        pref_key TEXT PRIMARY KEY,
        pref_value TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _seedInitialDefaults(Database db) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    // Deterministic IDs prevent duplicate defaults when syncing across devices.
    const defaultWallet = Wallet(
      id: 'default-wallet-cash',
      userId: 'local',
      name: 'Dompet Tunai',
      type: WalletType.cash,
      initialBalance: 0,
      colorHex: '#0F766E',
      iconKey: 'cash',
      includeInTotal: true,
      isArchived: false,
      updatedAt: 1,
    );
    await db.insert(
      tableWallets,
      defaultWallet.copyWith(updatedAt: now).toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

    const expenseDefaults = <(String, String, String, String)>[
      ('cat-exp-food', 'Makan & Minum', '#9A3412', 'food'),
      ('cat-exp-transport', 'Transportasi', '#1D4ED8', 'transport'),
      ('cat-exp-shopping', 'Belanja', '#8F5300', 'shopping'),
      ('cat-exp-bills', 'Tagihan & Utilitas', '#0E7490', 'bills'),
      ('cat-exp-entertainment', 'Hiburan', '#3F4945', 'entertainment'),
      ('cat-exp-health', 'Kesehatan', '#B42318', 'health'),
      ('cat-exp-education', 'Pendidikan', '#1D4ED8', 'education'),
      ('cat-exp-fee', 'Biaya Admin', '#3F4945', 'fee'),
      ('cat-exp-other', 'Lainnya', '#3F4945', 'other'),
    ];

    const incomeDefaults = <(String, String, String, String)>[
      ('cat-inc-salary', 'Gaji', '#146C43', 'salary'),
      ('cat-inc-bonus', 'Bonus/THR', '#0F766E', 'bonus'),
      ('cat-inc-business', 'Usaha/Freelance', '#0E7490', 'business'),
      ('cat-inc-investment', 'Investasi/Dividen', '#1D4ED8', 'investment'),
      ('cat-inc-gift', 'Hadiah', '#8F5300', 'gift'),
      ('cat-inc-other', 'Lainnya', '#3F4945', 'other'),
    ];

    final batch = db.batch();
    for (final (id, name, color, icon) in expenseDefaults) {
      batch.insert(
        tableCategories,
        CategoryItem(
          id: id,
          userId: 'local',
          name: name,
          txType: TxType.expense,
          colorHex: color,
          iconKey: icon,
          isDefault: true,
          isArchived: false,
          updatedAt: now,
        ).toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    for (final (id, name, color, icon) in incomeDefaults) {
      batch.insert(
        tableCategories,
        CategoryItem(
          id: id,
          userId: 'local',
          name: name,
          txType: TxType.income,
          colorHex: color,
          iconKey: icon,
          isDefault: true,
          isArchived: false,
          updatedAt: now,
        ).toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() => _db.close();

  Future<String?> getPref(String key) async {
    final rows = await _db.query(
      tablePrefs,
      where: 'pref_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['pref_value'] as String?;
  }

  Future<void> setPref(String key, String value) async {
    await _db.insert(
      tablePrefs,
      {'pref_key': key, 'pref_value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Wallet>> listWallets({bool includeDeleted = false}) async {
    final rows = await _db.query(
      tableWallets,
      where: includeDeleted ? null : 'deleted_at IS NULL',
      orderBy: 'is_archived ASC, name ASC',
    );
    return rows.map(Wallet.fromMap).toList();
  }

  Future<List<CategoryItem>> listCategories({
    bool includeDeleted = false,
  }) async {
    final rows = await _db.query(
      tableCategories,
      where: includeDeleted ? null : 'deleted_at IS NULL',
      orderBy: 'is_default DESC, name ASC',
    );
    return rows.map(CategoryItem.fromMap).toList();
  }

  Future<List<LedgerTx>> listTransactions({
    bool includeDeleted = false,
  }) async {
    final rows = await _db.query(
      tableTransactions,
      where: includeDeleted ? null : 'deleted_at IS NULL',
      orderBy: 'occurred_at DESC, updated_at DESC',
    );
    return rows.map(LedgerTx.fromMap).toList();
  }

  Future<List<BudgetRule>> listBudgets({bool includeDeleted = false}) async {
    final rows = await _db.query(
      tableBudgets,
      where: includeDeleted ? null : 'deleted_at IS NULL',
      orderBy: 'year_month DESC, category_id ASC',
    );
    return rows.map(BudgetRule.fromMap).toList();
  }

  Future<void> upsertWallet(Wallet wallet, {bool queueSync = true}) async {
    await _db.transaction((txn) async {
      await txn.insert(
        tableWallets,
        wallet.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (queueSync) {
        await _enqueue(txn, tableWallets, wallet.id, wallet.updatedAt);
      }
    });
  }

  Future<void> upsertCategory(
    CategoryItem category, {
    bool queueSync = true,
  }) async {
    await _db.transaction((txn) async {
      await txn.insert(
        tableCategories,
        category.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (queueSync) {
        await _enqueue(txn, tableCategories, category.id, category.updatedAt);
      }
    });
  }

  Future<void> upsertTransaction(LedgerTx tx, {bool queueSync = true}) async {
    if (tx.txType == TxType.transfer && tx.walletId == tx.targetWalletId) {
      throw ArgumentError('Dompet asal dan tujuan transfer tidak boleh sama.');
    }
    if (tx.amount <= 0) {
      throw ArgumentError('Nominal transaksi harus lebih dari nol.');
    }
    await _db.transaction((txn) async {
      await txn.insert(
        tableTransactions,
        tx.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (queueSync) {
        await _enqueue(txn, tableTransactions, tx.id, tx.updatedAt);
      }
    });
  }

  Future<BudgetRule> saveBudgetRule({
    required String userId,
    required String categoryId,
    required String yearMonth,
    required int limitAmount,
    required int nowEpoch,
  }) async {
    return _db.transaction((txn) async {
      final existing = await txn.query(
        tableBudgets,
        where: 'user_id = ? AND category_id = ? AND year_month = ?',
        whereArgs: [userId, categoryId, yearMonth],
        limit: 1,
      );
      final id = existing.isNotEmpty
          ? (existing.first['id'] as String)
          : generateUuidV4();
      final rule = BudgetRule(
        id: id,
        userId: userId,
        categoryId: categoryId,
        yearMonth: yearMonth,
        limitAmount: limitAmount,
        updatedAt: nowEpoch,
      );
      await txn.insert(
        tableBudgets,
        rule.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _enqueue(txn, tableBudgets, rule.id, rule.updatedAt);
      return rule;
    });
  }

  Future<void> softDeleteBudget(String id, int nowEpoch) async {
    await _db.transaction((txn) async {
      await txn.update(
        tableBudgets,
        {'deleted_at': nowEpoch, 'updated_at': nowEpoch},
        where: 'id = ?',
        whereArgs: [id],
      );
      await _enqueue(txn, tableBudgets, id, nowEpoch);
    });
  }

  Future<int> copyBudgetsFromMonth({
    required String userId,
    required String fromYearMonth,
    required String toYearMonth,
    required int nowEpoch,
  }) async {
    final sourceRows = await _db.query(
      tableBudgets,
      where: 'year_month = ? AND deleted_at IS NULL',
      whereArgs: [fromYearMonth],
    );
    if (sourceRows.isEmpty) return 0;

    var copied = 0;
    for (final row in sourceRows) {
      final src = BudgetRule.fromMap(row);
      await saveBudgetRule(
        userId: userId,
        categoryId: src.categoryId,
        yearMonth: toYearMonth,
        limitAmount: src.limitAmount,
        nowEpoch: nowEpoch + copied,
      );
      copied++;
    }
    return copied;
  }

  Future<void> claimGuestDataForUser(String uid, int nowEpoch) async {
    await _db.transaction((txn) async {
      for (final table in [
        tableWallets,
        tableCategories,
        tableTransactions,
        tableBudgets,
      ]) {
        final rows = await txn.query(
          table,
          columns: ['id'],
          where: 'user_id = ? OR user_id = ?',
          whereArgs: ['local', uid],
        );
        await txn.update(
          table,
          {'user_id': uid},
          where: 'user_id = ?',
          whereArgs: ['local'],
        );
        for (final r in rows) {
          final id = r['id'] as String;
          await _enqueue(txn, table, id, nowEpoch);
        }
      }
    });
  }

  Future<List<SyncOutboxEntry>> listOutbox() async {
    final rows = await _db.query(tableOutbox, orderBy: 'updated_at ASC');
    return rows
        .map(
          (r) => SyncOutboxEntry(
            entityTable: r['entity_table'] as String,
            entityId: r['entity_id'] as String,
            updatedAt: (r['updated_at'] as num).toInt(),
          ),
        )
        .toList();
  }

  Future<int> countOutbox() async {
    final res = await _db.rawQuery('SELECT COUNT(*) AS c FROM $tableOutbox');
    return (res.first['c'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, Object?>?> getRawById(String table, String id) async {
    final rows = await _db.query(
      table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<void> removeOutboxEntry(
    String table,
    String id,
    int syncedUpdatedAt,
  ) async {
    await _db.delete(
      tableOutbox,
      where: 'entity_table = ? AND entity_id = ? AND updated_at <= ?',
      whereArgs: [table, id, syncedUpdatedAt],
    );
  }

  // Applies Last-Write-Wins based on updated_at so newer local edits survive.
  Future<bool> applyRemoteRow(String table, Map<String, Object?> remote) async {
    final id = remote['id'] as String?;
    if (id == null || id.isEmpty) return false;
    final remoteUpdated = (remote['updated_at'] as num?)?.toInt() ?? 0;

    return _db.transaction((txn) async {
      final existing = await txn.query(
        table,
        columns: ['updated_at'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final localUpdated =
            (existing.first['updated_at'] as num?)?.toInt() ?? 0;
        if (localUpdated > remoteUpdated) {
          return false;
        }
      }
      await txn.insert(
        table,
        remote,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return true;
    });
  }

  Future<Map<String, Object?>> exportFullBackupMap() async {
    final wallets = await _db.query(tableWallets);
    final categories = await _db.query(tableCategories);
    final transactions = await _db.query(tableTransactions);
    final budgets = await _db.query(tableBudgets);
    return {
      'schema_version': 1,
      'exported_at': DateTime.now().millisecondsSinceEpoch,
      'wallets': wallets,
      'categories': categories,
      'transactions': transactions,
      'budgets': budgets,
    };
  }

  Future<({int wallets, int categories, int transactions, int budgets})>
      importFullBackupMap(
    Map<String, Object?> payload, {
    required String activeUserId,
  }) async {
    final wallets = (payload['wallets'] as List?) ?? const [];
    final categories = (payload['categories'] as List?) ?? const [];
    final transactions = (payload['transactions'] as List?) ?? const [];
    final budgets = (payload['budgets'] as List?) ?? const [];
    final now = DateTime.now().millisecondsSinceEpoch;

    var wCount = 0;
    var cCount = 0;
    var tCount = 0;
    var bCount = 0;

    await _db.transaction((txn) async {
      for (final raw in wallets) {
        if (raw is! Map) continue;
        final w = Wallet.fromMap(Map<String, Object?>.from(raw)).copyWith(
          userId: activeUserId,
        );
        await txn.insert(
          tableWallets,
          w.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _enqueue(txn, tableWallets, w.id, now);
        wCount++;
      }
      for (final raw in categories) {
        if (raw is! Map) continue;
        final c = CategoryItem.fromMap(Map<String, Object?>.from(raw)).copyWith(
          userId: activeUserId,
        );
        await txn.insert(
          tableCategories,
          c.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _enqueue(txn, tableCategories, c.id, now);
        cCount++;
      }
      for (final raw in transactions) {
        if (raw is! Map) continue;
        final t = LedgerTx.fromMap(Map<String, Object?>.from(raw)).copyWith(
          userId: activeUserId,
        );
        if (t.amount <= 0) continue;
        await txn.insert(
          tableTransactions,
          t.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _enqueue(txn, tableTransactions, t.id, now);
        tCount++;
      }
      for (final raw in budgets) {
        if (raw is! Map) continue;
        final b = BudgetRule.fromMap(Map<String, Object?>.from(raw)).copyWith(
          userId: activeUserId,
        );
        if (b.limitAmount <= 0) continue;
        await txn.insert(
          tableBudgets,
          b.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _enqueue(txn, tableBudgets, b.id, now);
        bCount++;
      }
    });

    return (
      wallets: wCount,
      categories: cCount,
      transactions: tCount,
      budgets: bCount,
    );
  }

  static Future<void> _enqueue(
    DatabaseExecutor txn,
    String table,
    String id,
    int updatedAt,
  ) async {
    await txn.insert(
      tableOutbox,
      {
        'entity_table': table,
        'entity_id': id,
        'updated_at': updatedAt,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
