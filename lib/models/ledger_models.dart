import 'dart:math';

enum WalletType {
  cash('CASH', 'Tunai', 'cash'),
  bank('BANK', 'Rekening Bank', 'bank'),
  ewallet('EWALLET', 'E-Wallet', 'wallet'),
  card('CARD', 'Kartu / Lainnya', 'card');

  const WalletType(this.code, this.label, this.defaultIcon);
  final String code;
  final String label;
  final String defaultIcon;

  static WalletType fromCode(String code) {
    for (final item in WalletType.values) {
      if (item.code == code) return item;
    }
    return WalletType.cash;
  }
}

enum TxType {
  expense('EXPENSE', 'Pengeluaran'),
  income('INCOME', 'Pemasukan'),
  transfer('TRANSFER', 'Transfer');

  const TxType(this.code, this.label);
  final String code;
  final String label;

  static TxType fromCode(String code) {
    for (final item in TxType.values) {
      if (item.code == code) return item;
    }
    return TxType.expense;
  }
}

enum CurrencyFormatPref {
  idrSymbol('IDR_SYMBOL', 'Rp 150.000', 'Rp '),
  idrTight('IDR_TIGHT', 'Rp150.000', 'Rp'),
  idrCode('IDR_CODE', 'IDR 150.000', 'IDR ');

  const CurrencyFormatPref(this.code, this.example, this.prefix);
  final String code;
  final String example;
  final String prefix;

  static CurrencyFormatPref fromCode(String? code) {
    for (final item in CurrencyFormatPref.values) {
      if (item.code == code) return item;
    }
    return CurrencyFormatPref.idrSymbol;
  }
}

enum SyncPhase {
  localOnly,
  synced,
  syncing,
  offlinePending,
  error,
}

String generateUuidV4() {
  final rng = Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int b) => b.toRadixString(16).padLeft(2, '0');
  final h = bytes.map(hex).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-'
      '${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20, 32)}';
}

class Wallet {
  const Wallet({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.colorHex,
    required this.iconKey,
    required this.includeInTotal,
    required this.isArchived,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String userId;
  final String name;
  final WalletType type;
  final int initialBalance;
  final String colorHex;
  final String iconKey;
  final bool includeInTotal;
  final bool isArchived;
  final int updatedAt;
  final int? deletedAt;

  bool get isDeleted => deletedAt != null;

  Wallet copyWith({
    String? userId,
    String? name,
    WalletType? type,
    int? initialBalance,
    String? colorHex,
    String? iconKey,
    bool? includeInTotal,
    bool? isArchived,
    int? updatedAt,
    int? deletedAt,
    bool clearDeleted = false,
  }) {
    return Wallet(
      id: id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      type: type ?? this.type,
      initialBalance: initialBalance ?? this.initialBalance,
      colorHex: colorHex ?? this.colorHex,
      iconKey: iconKey ?? this.iconKey,
      includeInTotal: includeInTotal ?? this.includeInTotal,
      isArchived: isArchived ?? this.isArchived,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeleted ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'type': type.code,
        'initial_balance': initialBalance,
        'color_hex': colorHex,
        'icon_key': iconKey,
        'include_in_total': includeInTotal ? 1 : 0,
        'is_archived': isArchived ? 1 : 0,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory Wallet.fromMap(Map<String, Object?> m) => Wallet(
        id: m['id'] as String,
        userId: (m['user_id'] as String?) ?? 'local',
        name: m['name'] as String,
        type: WalletType.fromCode((m['type'] as String?) ?? 'CASH'),
        initialBalance: (m['initial_balance'] as num?)?.toInt() ?? 0,
        colorHex: (m['color_hex'] as String?) ?? '#0F766E',
        iconKey: (m['icon_key'] as String?) ?? 'cash',
        includeInTotal: ((m['include_in_total'] as num?)?.toInt() ?? 1) == 1,
        isArchived: ((m['is_archived'] as num?)?.toInt() ?? 0) == 1,
        updatedAt: (m['updated_at'] as num?)?.toInt() ?? 0,
        deletedAt: (m['deleted_at'] as num?)?.toInt(),
      );
}

class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.userId,
    required this.name,
    required this.txType,
    required this.colorHex,
    required this.iconKey,
    required this.isDefault,
    required this.isArchived,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String userId;
  final String name;
  final TxType txType;
  final String colorHex;
  final String iconKey;
  final bool isDefault;
  final bool isArchived;
  final int updatedAt;
  final int? deletedAt;

  bool get isDeleted => deletedAt != null;

  CategoryItem copyWith({
    String? userId,
    String? name,
    TxType? txType,
    String? colorHex,
    String? iconKey,
    bool? isDefault,
    bool? isArchived,
    int? updatedAt,
    int? deletedAt,
    bool clearDeleted = false,
  }) {
    return CategoryItem(
      id: id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      txType: txType ?? this.txType,
      colorHex: colorHex ?? this.colorHex,
      iconKey: iconKey ?? this.iconKey,
      isDefault: isDefault ?? this.isDefault,
      isArchived: isArchived ?? this.isArchived,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeleted ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'tx_type': txType.code,
        'color_hex': colorHex,
        'icon_key': iconKey,
        'is_default': isDefault ? 1 : 0,
        'is_archived': isArchived ? 1 : 0,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory CategoryItem.fromMap(Map<String, Object?> m) => CategoryItem(
        id: m['id'] as String,
        userId: (m['user_id'] as String?) ?? 'local',
        name: m['name'] as String,
        txType: TxType.fromCode((m['tx_type'] as String?) ?? 'EXPENSE'),
        colorHex: (m['color_hex'] as String?) ?? '#0F766E',
        iconKey: (m['icon_key'] as String?) ?? 'other',
        isDefault: ((m['is_default'] as num?)?.toInt() ?? 0) == 1,
        isArchived: ((m['is_archived'] as num?)?.toInt() ?? 0) == 1,
        updatedAt: (m['updated_at'] as num?)?.toInt() ?? 0,
        deletedAt: (m['deleted_at'] as num?)?.toInt(),
      );
}

class LedgerTx {
  const LedgerTx({
    required this.id,
    required this.userId,
    required this.txType,
    required this.amount,
    required this.feeAmount,
    required this.walletId,
    this.targetWalletId,
    this.categoryId,
    required this.occurredAt,
    required this.note,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String userId;
  final TxType txType;
  final int amount;
  final int feeAmount;
  final String walletId;
  final String? targetWalletId;
  final String? categoryId;
  final int occurredAt;
  final String note;
  final int updatedAt;
  final int? deletedAt;

  bool get isDeleted => deletedAt != null;

  LedgerTx copyWith({
    String? userId,
    TxType? txType,
    int? amount,
    int? feeAmount,
    String? walletId,
    String? targetWalletId,
    String? categoryId,
    int? occurredAt,
    String? note,
    int? updatedAt,
    int? deletedAt,
    bool clearDeleted = false,
  }) {
    return LedgerTx(
      id: id,
      userId: userId ?? this.userId,
      txType: txType ?? this.txType,
      amount: amount ?? this.amount,
      feeAmount: feeAmount ?? this.feeAmount,
      walletId: walletId ?? this.walletId,
      targetWalletId: targetWalletId ?? this.targetWalletId,
      categoryId: categoryId ?? this.categoryId,
      occurredAt: occurredAt ?? this.occurredAt,
      note: note ?? this.note,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeleted ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'user_id': userId,
        'tx_type': txType.code,
        'amount': amount,
        'fee_amount': feeAmount,
        'wallet_id': walletId,
        'target_wallet_id': targetWalletId,
        'category_id': categoryId,
        'occurred_at': occurredAt,
        'note': note,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory LedgerTx.fromMap(Map<String, Object?> m) => LedgerTx(
        id: m['id'] as String,
        userId: (m['user_id'] as String?) ?? 'local',
        txType: TxType.fromCode((m['tx_type'] as String?) ?? 'EXPENSE'),
        amount: (m['amount'] as num?)?.toInt() ?? 0,
        feeAmount: (m['fee_amount'] as num?)?.toInt() ?? 0,
        walletId: m['wallet_id'] as String,
        targetWalletId: m['target_wallet_id'] as String?,
        categoryId: m['category_id'] as String?,
        occurredAt: (m['occurred_at'] as num?)?.toInt() ?? 0,
        note: (m['note'] as String?) ?? '',
        updatedAt: (m['updated_at'] as num?)?.toInt() ?? 0,
        deletedAt: (m['deleted_at'] as num?)?.toInt(),
      );
}

class BudgetRule {
  const BudgetRule({
    required this.id,
    required this.userId,
    required this.categoryId,
    required this.yearMonth,
    required this.limitAmount,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String userId;
  // Empty string denotes total monthly budget across all expense categories.
  final String categoryId;
  final String yearMonth;
  final int limitAmount;
  final int updatedAt;
  final int? deletedAt;

  bool get isTotalBudget => categoryId.isEmpty;
  bool get isDeleted => deletedAt != null;

  BudgetRule copyWith({
    String? userId,
    String? categoryId,
    String? yearMonth,
    int? limitAmount,
    int? updatedAt,
    int? deletedAt,
    bool clearDeleted = false,
  }) {
    return BudgetRule(
      id: id,
      userId: userId ?? this.userId,
      categoryId: categoryId ?? this.categoryId,
      yearMonth: yearMonth ?? this.yearMonth,
      limitAmount: limitAmount ?? this.limitAmount,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeleted ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'user_id': userId,
        'category_id': categoryId,
        'year_month': yearMonth,
        'limit_amount': limitAmount,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory BudgetRule.fromMap(Map<String, Object?> m) => BudgetRule(
        id: m['id'] as String,
        userId: (m['user_id'] as String?) ?? 'local',
        categoryId: (m['category_id'] as String?) ?? '',
        yearMonth: m['year_month'] as String,
        limitAmount: (m['limit_amount'] as num?)?.toInt() ?? 0,
        updatedAt: (m['updated_at'] as num?)?.toInt() ?? 0,
        deletedAt: (m['deleted_at'] as num?)?.toInt(),
      );
}

enum BudgetLevel { safe, warning, exceeded }

class BudgetProgress {
  const BudgetProgress({
    required this.rule,
    required this.spent,
    this.category,
  });

  final BudgetRule rule;
  final int spent;
  final CategoryItem? category;

  int get limit => rule.limitAmount;
  int get remaining => limit - spent;
  int get overAmount => spent > limit ? spent - limit : 0;
  int get percent => limit <= 0 ? 0 : (spent * 100) ~/ limit;

  BudgetLevel get level {
    if (limit <= 0) return BudgetLevel.safe;
    if (spent >= limit) return BudgetLevel.exceeded;
    if (spent * 100 >= limit * 75) return BudgetLevel.warning;
    return BudgetLevel.safe;
  }

  String get statusLabel {
    return switch (level) {
      BudgetLevel.safe => 'Aman',
      BudgetLevel.warning => 'Waspada',
      BudgetLevel.exceeded => 'Melebihi batas',
    };
  }
}

class CategoryShare {
  const CategoryShare({
    required this.category,
    required this.amount,
    required this.percentTenths,
  });

  final CategoryItem category;
  final int amount;
  // Stored in tenths of a percent (e.g. 245 = 24.5%) to avoid float drift.
  final int percentTenths;
}

class CashflowPoint {
  const CashflowPoint({
    required this.label,
    required this.income,
    required this.expense,
  });

  final String label;
  final int income;
  final int expense;
}

class LedgerCalculator {
  const LedgerCalculator._();

  static Map<String, int> computeWalletBalances({
    required List<Wallet> wallets,
    required List<LedgerTx> activeTransactions,
  }) {
    final balances = <String, int>{
      for (final w in wallets)
        if (!w.isDeleted) w.id: w.initialBalance,
    };

    for (final tx in activeTransactions) {
      if (tx.isDeleted) continue;
      switch (tx.txType) {
        case TxType.income:
          if (balances.containsKey(tx.walletId)) {
            balances[tx.walletId] = balances[tx.walletId]! + tx.amount;
          }
        case TxType.expense:
          if (balances.containsKey(tx.walletId)) {
            balances[tx.walletId] = balances[tx.walletId]! - tx.amount;
          }
        case TxType.transfer:
          if (balances.containsKey(tx.walletId)) {
            balances[tx.walletId] =
                balances[tx.walletId]! - tx.amount - tx.feeAmount;
          }
          final targetId = tx.targetWalletId;
          if (targetId != null && balances.containsKey(targetId)) {
            balances[targetId] = balances[targetId]! + tx.amount;
          }
      }
    }
    return balances;
  }

  static int computeNetBalance({
    required List<Wallet> wallets,
    required Map<String, int> balances,
  }) {
    var total = 0;
    for (final w in wallets) {
      if (!w.isDeleted && !w.isArchived && w.includeInTotal) {
        total += balances[w.id] ?? w.initialBalance;
      }
    }
    return total;
  }

  static ({int income, int expense, int net}) computeMonthlyCashflow({
    required List<LedgerTx> activeTransactions,
    required String yearMonth,
  }) {
    var income = 0;
    var expense = 0;
    for (final tx in activeTransactions) {
      if (tx.isDeleted) continue;
      if (yearMonthOfEpoch(tx.occurredAt) != yearMonth) continue;
      if (tx.txType == TxType.income) {
        income += tx.amount;
      } else if (tx.txType == TxType.expense) {
        expense += tx.amount;
      }
    }
    return (income: income, expense: expense, net: income - expense);
  }

  static List<BudgetProgress> computeBudgetProgress({
    required List<BudgetRule> rules,
    required List<LedgerTx> activeTransactions,
    required Map<String, CategoryItem> categoryMap,
    required String yearMonth,
  }) {
    final spentByCat = <String, int>{};
    var totalSpent = 0;

    for (final tx in activeTransactions) {
      if (tx.isDeleted || tx.txType != TxType.expense) continue;
      if (yearMonthOfEpoch(tx.occurredAt) != yearMonth) continue;
      totalSpent += tx.amount;
      final cid = tx.categoryId;
      if (cid != null && cid.isNotEmpty) {
        spentByCat[cid] = (spentByCat[cid] ?? 0) + tx.amount;
      }
    }

    final items = <BudgetProgress>[];
    for (final rule in rules) {
      if (rule.isDeleted || rule.yearMonth != yearMonth) continue;
      final spent =
          rule.isTotalBudget ? totalSpent : (spentByCat[rule.categoryId] ?? 0);
      items.add(
        BudgetProgress(
          rule: rule,
          spent: spent,
          category: rule.isTotalBudget ? null : categoryMap[rule.categoryId],
        ),
      );
    }

    items.sort((a, b) {
      if (a.rule.isTotalBudget != b.rule.isTotalBudget) {
        return a.rule.isTotalBudget ? -1 : 1;
      }
      return b.percent.compareTo(a.percent);
    });
    return items;
  }

  static List<CategoryShare> computeCategoryShares({
    required List<LedgerTx> activeTransactions,
    required Map<String, CategoryItem> categoryMap,
    required String yearMonth,
  }) {
    final totals = <String, int>{};
    var grandTotal = 0;

    for (final tx in activeTransactions) {
      if (tx.isDeleted || tx.txType != TxType.expense) continue;
      if (yearMonthOfEpoch(tx.occurredAt) != yearMonth) continue;
      final cid = tx.categoryId ?? '';
      if (!categoryMap.containsKey(cid)) continue;
      totals[cid] = (totals[cid] ?? 0) + tx.amount;
      grandTotal += tx.amount;
    }

    if (grandTotal <= 0) return const [];

    final shares = <CategoryShare>[];
    for (final entry in totals.entries) {
      final cat = categoryMap[entry.key];
      if (cat == null) continue;
      final tenths = (entry.value * 1000) ~/ grandTotal;
      shares.add(
        CategoryShare(
          category: cat,
          amount: entry.value,
          percentTenths: tenths,
        ),
      );
    }
    shares.sort((a, b) => b.amount.compareTo(a.amount));
    return shares;
  }

  static String yearMonthOfEpoch(int epochMs) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMs);
    final m = dt.month.toString().padLeft(2, '0');
    return '${dt.year}-$m';
  }
}
