import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';

import 'backup_service.dart';
import 'firebase_sync.dart';
import 'formatters.dart';
import 'ledger_db.dart';
import 'models/ledger_models.dart';

class LedgerController extends ChangeNotifier {
  LedgerController({
    required this.db,
    CloudGateway? cloud,
    this.monitorConnectivity = true,
  }) : _cloud = cloud ?? FirebaseCloudGateway();

  final LedgerDatabase db;
  final CloudGateway _cloud;
  final bool monitorConnectivity;

  StreamSubscription<List<ConnectivityResult>>? _connSub;
  StreamSubscription<AuthAccount?>? _authSub;

  bool isLoading = true;
  String? loadError;

  List<Wallet> wallets = const [];
  List<CategoryItem> categories = const [];
  List<LedgerTx> transactions = const [];
  List<BudgetRule> budgets = const [];

  ThemeMode themeMode = ThemeMode.system;
  bool privacyMode = false;
  CurrencyFormatPref currencyPref = CurrencyFormatPref.idrSymbol;
  bool onboardingDismissed = false;

  String selectedMonth = LedgerCalculator.yearMonthOfEpoch(
    DateTime.now().millisecondsSinceEpoch,
  );

  TxType? filterType;
  String? filterWalletId;
  String? filterCategoryId;
  DateTime? filterStartDate;
  DateTime? filterEndDate;
  String searchQuery = '';

  bool isOnline = true;
  SyncPhase syncPhase = SyncPhase.localOnly;
  int pendingOutboxCount = 0;
  String? syncErrorMessage;

  CloudGateway get cloud => _cloud;
  AuthAccount? get account => _cloud.currentAccount;
  String get activeUserId => _cloud.currentAccount?.uid ?? 'local';

  List<Wallet> get activeWallets =>
      wallets.where((w) => !w.isDeleted && !w.isArchived).toList();

  List<Wallet> get archivedWallets =>
      wallets.where((w) => !w.isDeleted && w.isArchived).toList();

  Map<String, Wallet> get walletMap => {
        for (final w in wallets) w.id: w,
      };

  Map<String, CategoryItem> get categoryMap => {
        for (final c in categories) c.id: c,
      };

  Map<String, int> get walletBalances => LedgerCalculator.computeWalletBalances(
        wallets: wallets,
        activeTransactions: transactions,
      );

  int get netBalance => LedgerCalculator.computeNetBalance(
        wallets: wallets,
        balances: walletBalances,
      );

  ({int income, int expense, int net}) get monthlyCashflow =>
      LedgerCalculator.computeMonthlyCashflow(
        activeTransactions: transactions,
        yearMonth: selectedMonth,
      );

  List<BudgetProgress> get monthlyBudgets =>
      LedgerCalculator.computeBudgetProgress(
        rules: budgets,
        activeTransactions: transactions,
        categoryMap: categoryMap,
        yearMonth: selectedMonth,
      );

  List<CategoryShare> get monthlyCategoryShares =>
      LedgerCalculator.computeCategoryShares(
        activeTransactions: transactions,
        categoryMap: categoryMap,
        yearMonth: selectedMonth,
      );

  List<CashflowPoint> get sixMonthTrend {
    final months = <String>[];
    var cursor = selectedMonth;
    for (var i = 0; i < 6; i++) {
      months.add(cursor);
      cursor = LedgerFormat.previousYearMonth(cursor);
    }
    final ordered = months.reversed.toList();
    return ordered.map((ym) {
      final cf = LedgerCalculator.computeMonthlyCashflow(
        activeTransactions: transactions,
        yearMonth: ym,
      );
      return CashflowPoint(
        label: LedgerFormat.shortMonthLabel(ym),
        income: cf.income,
        expense: cf.expense,
      );
    }).toList();
  }

  List<CategoryItem> categoriesForType(
    TxType type, {
    bool includeArchived = false,
  }) {
    final filtered = categories
        .where(
          (c) =>
              !c.isDeleted &&
              c.txType == type &&
              (includeArchived || !c.isArchived),
        )
        .toList();

    // Places recently and frequently used categories at the top for 1-tap entry.
    final usageCount = <String, int>{};
    final lastUsed = <String, int>{};
    for (final tx in transactions) {
      if (tx.isDeleted || tx.txType != type) continue;
      final cid = tx.categoryId;
      if (cid == null) continue;
      usageCount[cid] = (usageCount[cid] ?? 0) + 1;
      final prev = lastUsed[cid] ?? 0;
      if (tx.occurredAt > prev) {
        lastUsed[cid] = tx.occurredAt;
      }
    }

    filtered.sort((a, b) {
      final lastA = lastUsed[a.id] ?? 0;
      final lastB = lastUsed[b.id] ?? 0;
      if (lastA != lastB) return lastB.compareTo(lastA);
      final cntA = usageCount[a.id] ?? 0;
      final cntB = usageCount[b.id] ?? 0;
      if (cntA != cntB) return cntB.compareTo(cntA);
      return a.name.compareTo(b.name);
    });
    return filtered;
  }

  List<LedgerTx> get filteredTransactions {
    final q = searchQuery.trim().toLowerCase();
    final qDigits = q.replaceAll('.', '').replaceAll(',', '');

    return transactions.where((tx) {
      if (tx.isDeleted) return false;
      if (filterType != null && tx.txType != filterType) return false;
      if (filterWalletId != null &&
          tx.walletId != filterWalletId &&
          tx.targetWalletId != filterWalletId) {
        return false;
      }
      if (filterCategoryId != null && tx.categoryId != filterCategoryId) {
        return false;
      }
      if (filterStartDate != null) {
        final startMs = DateTime(
          filterStartDate!.year,
          filterStartDate!.month,
          filterStartDate!.day,
        ).millisecondsSinceEpoch;
        if (tx.occurredAt < startMs) return false;
      }
      if (filterEndDate != null) {
        final endMs = DateTime(
          filterEndDate!.year,
          filterEndDate!.month,
          filterEndDate!.day,
          23,
          59,
          59,
          999,
        ).millisecondsSinceEpoch;
        if (tx.occurredAt > endMs) return false;
      } else if (filterStartDate == null && q.isEmpty) {
        if (LedgerCalculator.yearMonthOfEpoch(tx.occurredAt) != selectedMonth) {
          return false;
        }
      }

      if (q.isNotEmpty) {
        final noteMatch = tx.note.toLowerCase().contains(q);
        final catName = categoryMap[tx.categoryId ?? '']?.name.toLowerCase() ?? '';
        final walletName = walletMap[tx.walletId]?.name.toLowerCase() ?? '';
        final amountMatch =
            qDigits.isNotEmpty && tx.amount.toString().contains(qDigits);
        if (!noteMatch &&
            !catName.contains(q) &&
            !walletName.contains(q) &&
            !amountMatch) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  String get syncStatusLabel {
    if (account == null) {
      return pendingOutboxCount > 0
          ? 'Mode lokal ($pendingOutboxCount perubahan di perangkat)'
          : 'Mode lokal siap pakai';
    }
    return switch (syncPhase) {
      SyncPhase.syncing => 'Menyinkronkan...',
      SyncPhase.synced => 'Tersinkron',
      SyncPhase.offlinePending =>
        'Offline ($pendingOutboxCount perubahan tertunda)',
      SyncPhase.error =>
        'Gagal sinkron ($pendingOutboxCount perubahan tertunda)',
      SyncPhase.localOnly => 'Mode lokal',
    };
  }

  Future<void> initialize() async {
    isLoading = true;
    loadError = null;
    notifyListeners();

    try {
      await _cloud.init();
      _authSub?.cancel();
      _authSub = _cloud.accountChanges.listen((acc) async {
        if (acc != null) {
          await db.claimGuestDataForUser(
            acc.uid,
            DateTime.now().millisecondsSinceEpoch,
          );
          await syncNow();
        } else {
          await _refreshSyncMeta();
          notifyListeners();
        }
      });

      if (monitorConnectivity) {
        try {
          final currentConn = await Connectivity().checkConnectivity();
          isOnline = !currentConn.contains(ConnectivityResult.none);
          _connSub?.cancel();
          _connSub = Connectivity().onConnectivityChanged.listen((results) {
            final nowOnline = !results.contains(ConnectivityResult.none);
            final becameOnline = !isOnline && nowOnline;
            isOnline = nowOnline;
            if (becameOnline && account != null) {
              syncNow();
            } else {
              _refreshSyncMeta();
            }
          });
        } catch (_) {
          isOnline = true;
        }
      }

      await _loadPreferences();
      await reloadFromDb();
      isLoading = false;
      notifyListeners();

      if (account != null && isOnline) {
        unawaited(syncNow());
      }
    } catch (e) {
      isLoading = false;
      loadError = 'Gagal memuat buku kas lokal: $e';
      notifyListeners();
    }
  }

  Future<void> _loadPreferences() async {
    final rawTheme = await db.getPref('theme_mode');
    themeMode = switch (rawTheme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    privacyMode = (await db.getPref('privacy_mode')) == '1';
    currencyPref = CurrencyFormatPref.fromCode(
      await db.getPref('currency_format'),
    );
    onboardingDismissed = (await db.getPref('onboarding_dismissed')) == '1';
  }

  Future<void> reloadFromDb() async {
    wallets = await db.listWallets();
    categories = await db.listCategories();
    transactions = await db.listTransactions();
    budgets = await db.listBudgets();
    await _refreshSyncMeta();
    notifyListeners();
  }

  Future<void> _refreshSyncMeta() async {
    pendingOutboxCount = await db.countOutbox();
    if (account == null) {
      syncPhase = SyncPhase.localOnly;
    } else if (!isOnline) {
      syncPhase = SyncPhase.offlinePending;
    } else if (syncPhase != SyncPhase.syncing && syncPhase != SyncPhase.error) {
      syncPhase =
          pendingOutboxCount == 0 ? SyncPhase.synced : SyncPhase.offlinePending;
    }
  }

  String formatMoney(int amount, {bool showPlus = false, bool forceVisible = false}) {
    return LedgerFormat.rupiah(
      amount,
      pref: currencyPref,
      masked: privacyMode && !forceVisible,
      showPlus: showPlus,
    );
  }

  Future<void> togglePrivacyMode() async {
    privacyMode = !privacyMode;
    await db.setPref('privacy_mode', privacyMode ? '1' : '0');
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await db.setPref('theme_mode', raw);
    notifyListeners();
  }

  Future<void> setCurrencyFormat(CurrencyFormatPref pref) async {
    currencyPref = pref;
    await db.setPref('currency_format', pref.code);
    notifyListeners();
  }

  Future<void> dismissOnboarding() async {
    onboardingDismissed = true;
    await db.setPref('onboarding_dismissed', '1');
    notifyListeners();
  }

  void selectMonth(String ym) {
    selectedMonth = ym;
    notifyListeners();
  }

  void stepMonth(int delta) {
    selectedMonth = delta < 0
        ? LedgerFormat.previousYearMonth(selectedMonth)
        : LedgerFormat.nextYearMonth(selectedMonth);
    notifyListeners();
  }

  void updateFilters({
    TxType? type,
    bool clearType = false,
    String? walletId,
    bool clearWallet = false,
    String? categoryId,
    bool clearCategory = false,
    DateTime? startDate,
    DateTime? endDate,
    bool clearDates = false,
    String? query,
  }) {
    if (clearType) {
      filterType = null;
    } else if (type != null) {
      filterType = type;
    }
    if (clearWallet) {
      filterWalletId = null;
    } else if (walletId != null) {
      filterWalletId = walletId;
    }
    if (clearCategory) {
      filterCategoryId = null;
    } else if (categoryId != null) {
      filterCategoryId = categoryId;
    }
    if (clearDates) {
      filterStartDate = null;
      filterEndDate = null;
    } else {
      if (startDate != null) filterStartDate = startDate;
      if (endDate != null) filterEndDate = endDate;
    }
    if (query != null) {
      searchQuery = query;
    }
    notifyListeners();
  }

  void clearAllFilters() {
    filterType = null;
    filterWalletId = null;
    filterCategoryId = null;
    filterStartDate = null;
    filterEndDate = null;
    searchQuery = '';
    notifyListeners();
  }

  Future<LedgerTx> saveTransaction({
    String? existingId,
    required TxType txType,
    required int amount,
    int feeAmount = 0,
    required String walletId,
    String? targetWalletId,
    String? categoryId,
    required DateTime occurredAt,
    String note = '',
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final tx = LedgerTx(
      id: existingId ?? generateUuidV4(),
      userId: activeUserId,
      txType: txType,
      amount: amount,
      feeAmount: txType == TxType.transfer ? feeAmount : 0,
      walletId: walletId,
      targetWalletId: txType == TxType.transfer ? targetWalletId : null,
      categoryId: txType == TxType.transfer ? null : categoryId,
      occurredAt: occurredAt.millisecondsSinceEpoch,
      note: note.trim(),
      updatedAt: now,
    );
    await db.upsertTransaction(tx);
    await reloadFromDb();
    _triggerBackgroundSync();
    return tx;
  }

  Future<void> deleteTransaction(LedgerTx tx) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.upsertTransaction(
      tx.copyWith(updatedAt: now, deletedAt: now),
    );
    await reloadFromDb();
    _triggerBackgroundSync();
  }

  Future<void> restoreTransaction(LedgerTx tx) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.upsertTransaction(
      tx.copyWith(updatedAt: now, clearDeleted: true),
    );
    await reloadFromDb();
    _triggerBackgroundSync();
  }

  Future<void> saveWallet({
    String? existingId,
    required String name,
    required WalletType type,
    required int initialBalance,
    required String colorHex,
    required String iconKey,
    required bool includeInTotal,
    bool isArchived = false,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final wallet = Wallet(
      id: existingId ?? generateUuidV4(),
      userId: activeUserId,
      name: name.trim(),
      type: type,
      initialBalance: initialBalance,
      colorHex: colorHex,
      iconKey: iconKey,
      includeInTotal: includeInTotal,
      isArchived: isArchived,
      updatedAt: now,
    );
    await db.upsertWallet(wallet);
    await reloadFromDb();
    _triggerBackgroundSync();
  }

  Future<void> toggleWalletArchived(Wallet wallet) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.upsertWallet(
      wallet.copyWith(isArchived: !wallet.isArchived, updatedAt: now),
    );
    await reloadFromDb();
    _triggerBackgroundSync();
  }

  Future<void> saveCategory({
    String? existingId,
    required String name,
    required TxType txType,
    required String colorHex,
    required String iconKey,
    bool isDefault = false,
    bool isArchived = false,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final cat = CategoryItem(
      id: existingId ?? generateUuidV4(),
      userId: activeUserId,
      name: name.trim(),
      txType: txType,
      colorHex: colorHex,
      iconKey: iconKey,
      isDefault: isDefault,
      isArchived: isArchived,
      updatedAt: now,
    );
    await db.upsertCategory(cat);
    await reloadFromDb();
    _triggerBackgroundSync();
  }

  Future<void> toggleCategoryArchived(CategoryItem cat) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.upsertCategory(
      cat.copyWith(isArchived: !cat.isArchived, updatedAt: now),
    );
    await reloadFromDb();
    _triggerBackgroundSync();
  }

  Future<void> saveBudget({
    required String categoryId,
    required int limitAmount,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.saveBudgetRule(
      userId: activeUserId,
      categoryId: categoryId,
      yearMonth: selectedMonth,
      limitAmount: limitAmount,
      nowEpoch: now,
    );
    await reloadFromDb();
    _triggerBackgroundSync();
  }

  Future<void> removeBudget(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.softDeleteBudget(id, now);
    await reloadFromDb();
    _triggerBackgroundSync();
  }

  Future<int> copyPreviousMonthBudgets() async {
    final prevMonth = LedgerFormat.previousYearMonth(selectedMonth);
    final copied = await db.copyBudgetsFromMonth(
      userId: activeUserId,
      fromYearMonth: prevMonth,
      toYearMonth: selectedMonth,
      nowEpoch: DateTime.now().millisecondsSinceEpoch,
    );
    if (copied > 0) {
      await reloadFromDb();
      _triggerBackgroundSync();
    }
    return copied;
  }

  Future<void> registerAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final acc = await _cloud.register(
      name: name,
      email: email,
      password: password,
    );
    await db.claimGuestDataForUser(
      acc.uid,
      DateTime.now().millisecondsSinceEpoch,
    );
    await dismissOnboarding();
    await syncNow();
  }

  Future<void> signInAccount({
    required String email,
    required String password,
  }) async {
    final acc = await _cloud.signIn(email: email, password: password);
    await db.claimGuestDataForUser(
      acc.uid,
      DateTime.now().millisecondsSinceEpoch,
    );
    await dismissOnboarding();
    await syncNow();
  }

  Future<void> signOutAccount() async {
    await _cloud.signOut();
    syncPhase = SyncPhase.localOnly;
    syncErrorMessage = null;
    await _refreshSyncMeta();
    notifyListeners();
  }

  Future<void> syncNow() async {
    final acc = account;
    if (acc == null) {
      await _refreshSyncMeta();
      notifyListeners();
      return;
    }
    if (!isOnline) {
      syncPhase = SyncPhase.offlinePending;
      notifyListeners();
      return;
    }

    syncPhase = SyncPhase.syncing;
    syncErrorMessage = null;
    notifyListeners();

    try {
      await _cloud.syncDelta(db, acc.uid);
      wallets = await db.listWallets();
      categories = await db.listCategories();
      transactions = await db.listTransactions();
      budgets = await db.listBudgets();
      pendingOutboxCount = await db.countOutbox();
      syncPhase = SyncPhase.synced;
      notifyListeners();
    } catch (e) {
      pendingOutboxCount = await db.countOutbox();
      syncPhase = SyncPhase.error;
      syncErrorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> exportFilteredCsv() async {
    final csv = BackupService.buildTransactionsCsv(
      transactions: filteredTransactions,
      walletMap: walletMap,
      categoryMap: categoryMap,
    );
    await BackupService.shareCsvContent(csv, selectedMonth);
  }

  Future<void> exportFullJson() async {
    final map = await db.exportFullBackupMap();
    final jsonStr = BackupService.encodeBackupJson(map);
    await BackupService.shareJsonContent(jsonStr, selectedMonth);
  }

  Future<({int wallets, int categories, int transactions, int budgets})?>
      importFullJsonFromPicker() async {
    final raw = await BackupService.pickJsonContent();
    if (raw == null) return null;
    final parsed = BackupService.decodeBackupJson(raw);
    final summary = await db.importFullBackupMap(
      parsed,
      activeUserId: activeUserId,
    );
    await reloadFromDb();
    _triggerBackgroundSync();
    return summary;
  }

  void _triggerBackgroundSync() {
    if (account != null && isOnline) {
      unawaited(syncNow());
    }
  }

  @override
  void dispose() {
    _connSub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}
