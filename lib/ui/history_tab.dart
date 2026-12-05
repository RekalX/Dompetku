import 'package:material_ui/material_ui.dart';

import '../formatters.dart';
import '../ledger_controller.dart';
import '../models/ledger_models.dart';
import '../theme/tokens.dart';
import 'quick_entry_sheet.dart';
import 'shared_widgets.dart';

class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key, required this.controller});
  final LedgerController controller;

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final initial = widget.controller.filterStartDate != null &&
            widget.controller.filterEndDate != null
        ? DateTimeRange(
            start: widget.controller.filterStartDate!,
            end: widget.controller.filterEndDate!,
          )
        : DateTimeRange(
            start: DateTime(now.year, now.month, 1),
            end: now,
          );
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: initial,
    );
    if (picked == null) return;
    widget.controller.updateFilters(
      startDate: picked.start,
      endDate: picked.end,
    );
  }

  Future<void> _exportCsv() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.controller.exportFilteredCsv();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengekspor CSV: $e')),
      );
    }
  }

  Future<void> _deleteWithUndo(LedgerTx tx) async {
    final messenger = ScaffoldMessenger.of(context);
    await widget.controller.deleteTransaction(tx);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Transaksi dihapus.'),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () {
            widget.controller.restoreTransaction(tx);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final ctrl = widget.controller;
    final items = ctrl.filteredTransactions;
    final hasActiveFilter = ctrl.filterType != null ||
        ctrl.filterWalletId != null ||
        ctrl.filterCategoryId != null ||
        ctrl.filterStartDate != null ||
        ctrl.searchQuery.trim().isNotEmpty;

    final groups = _groupByDay(items);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            LedgerSpace.md,
            LedgerSpace.sm,
            LedgerSpace.md,
            LedgerSpace.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => ctrl.updateFilters(query: v),
                      decoration: InputDecoration(
                        hintText: 'Cari catatan, kategori, atau nominal',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: ctrl.searchQuery.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  ctrl.updateFilters(query: '');
                                },
                                tooltip: 'Bersihkan pencarian',
                                icon: const Icon(Icons.clear, size: 18),
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: LedgerSpace.xs),
                  OutlinedButton.icon(
                    onPressed: items.isEmpty ? null : _exportCsv,
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('CSV'),
                  ),
                ],
              ),
              const SizedBox(height: LedgerSpace.xs),
              if (ctrl.filterStartDate == null)
                MonthSwitcherBar(
                  yearMonth: ctrl.selectedMonth,
                  onPrevious: () => ctrl.stepMonth(-1),
                  onNext: () => ctrl.stepMonth(1),
                  trailing: IconButton(
                    onPressed: _pickDateRange,
                    tooltip: 'Filter rentang tanggal kustom',
                    icon: const Icon(Icons.date_range_outlined, size: 20),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LedgerSpace.sm,
                    vertical: LedgerSpace.xs,
                  ),
                  decoration: BoxDecoration(
                    color: c.accentSoft,
                    borderRadius: LedgerRadius.borderSm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Rentang: ${ctrl.filterStartDate!.day}/${ctrl.filterStartDate!.month}/${ctrl.filterStartDate!.year} s/d '
                          '${ctrl.filterEndDate!.day}/${ctrl.filterEndDate!.month}/${ctrl.filterEndDate!.year}',
                          style: LedgerType.labelStrong(c),
                        ),
                      ),
                      TextButton(
                        onPressed: () => ctrl.updateFilters(clearDates: true),
                        child: const Text('Hapus tanggal'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: LedgerSpace.xs),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      selected: ctrl.filterType == null,
                      onSelected: (_) => ctrl.updateFilters(clearType: true),
                    ),
                    const SizedBox(width: LedgerSpace.xs),
                    for (final t in TxType.values) ...[
                      ChoiceChip(
                        label: Text(t.label),
                        selected: ctrl.filterType == t,
                        onSelected: (_) => ctrl.updateFilters(
                          type: ctrl.filterType == t ? null : t,
                          clearType: ctrl.filterType == t,
                        ),
                      ),
                      const SizedBox(width: LedgerSpace.xs),
                    ],
                    _WalletFilterButton(controller: ctrl),
                    const SizedBox(width: LedgerSpace.xs),
                    _CategoryFilterButton(controller: ctrl),
                    if (hasActiveFilter) ...[
                      const SizedBox(width: LedgerSpace.xs),
                      TextButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          ctrl.clearAllFilters();
                        },
                        child: const Text('Reset filter'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: items.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(LedgerSpace.md),
                  children: [
                    if (hasActiveFilter)
                      LedgerEmptyState(
                        title: 'Tidak ada hasil yang cocok',
                        reason:
                            'Tidak ditemukan transaksi yang sesuai dengan kata kunci atau filter saat ini.',
                        actionLabel: 'Hapus semua filter',
                        onAction: () {
                          _searchCtrl.clear();
                          ctrl.clearAllFilters();
                        },
                      )
                    else
                      LedgerEmptyState(
                        title: 'Belum ada transaksi bulan ini',
                        reason:
                            'Catatan pemasukan, pengeluaran, dan transfer pada periode ini akan tampil dikelompokkan per hari.',
                        actionLabel: 'Catat transaksi',
                        onAction: () => showQuickEntrySheet(
                          context,
                          controller: ctrl,
                        ),
                      ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: groups.length,
                  itemBuilder: (context, idx) {
                    final grp = groups[idx];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: LedgerSpace.md,
                            vertical: LedgerSpace.xs,
                          ),
                          color: c.paper2,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  grp.header,
                                  style: LedgerType.labelStrong(c),
                                ),
                              ),
                              if (grp.dayIncome > 0) ...[
                                Text(
                                  ctrl.formatMoney(
                                    grp.dayIncome,
                                    showPlus: true,
                                  ),
                                  style: LedgerType.caption(c, color: c.income),
                                ),
                                const SizedBox(width: LedgerSpace.sm),
                              ],
                              if (grp.dayExpense > 0)
                                Text(
                                  '-${ctrl.formatMoney(grp.dayExpense)}',
                                  style: LedgerType.caption(
                                    c,
                                    color: c.expense,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        for (final tx in grp.items) ...[
                          TransactionRowTile(
                            tx: tx,
                            controller: ctrl,
                            onTap: () => showQuickEntrySheet(
                              context,
                              controller: ctrl,
                              existing: tx,
                            ),
                            onDelete: () => _deleteWithUndo(tx),
                          ),
                          const Divider(height: 1),
                        ],
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  static List<_DayGroup> _groupByDay(List<LedgerTx> list) {
    final groups = <_DayGroup>[];
    String? currentKey;
    var bucket = <LedgerTx>[];
    int headerEpoch = 0;

    void flush() {
      if (bucket.isEmpty) return;
      var inc = 0;
      var exp = 0;
      for (final t in bucket) {
        if (t.txType == TxType.income) inc += t.amount;
        if (t.txType == TxType.expense) exp += t.amount;
      }
      groups.add(
        _DayGroup(
          header: LedgerFormat.dayGroupHeader(headerEpoch),
          dayIncome: inc,
          dayExpense: exp,
          items: bucket,
        ),
      );
    }

    for (final tx in list) {
      final dt = DateTime.fromMillisecondsSinceEpoch(tx.occurredAt);
      final key = '${dt.year}-${dt.month}-${dt.day}';
      if (key != currentKey) {
        flush();
        currentKey = key;
        headerEpoch = tx.occurredAt;
        bucket = <LedgerTx>[];
      }
      bucket.add(tx);
    }
    flush();
    return groups;
  }
}

class _DayGroup {
  const _DayGroup({
    required this.header,
    required this.dayIncome,
    required this.dayExpense,
    required this.items,
  });

  final String header;
  final int dayIncome;
  final int dayExpense;
  final List<LedgerTx> items;
}

class _WalletFilterButton extends StatelessWidget {
  const _WalletFilterButton({required this.controller});
  final LedgerController controller;

  @override
  Widget build(BuildContext context) {
    final selected = controller.filterWalletId == null
        ? null
        : controller.walletMap[controller.filterWalletId!];

    return PopupMenuButton<String>(
      tooltip: 'Filter dompet',
      onSelected: (val) {
        if (val == '__all__') {
          controller.updateFilters(clearWallet: true);
        } else {
          controller.updateFilters(walletId: val);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: '__all__', child: Text('Semua dompet')),
        for (final w in controller.wallets.where((w) => !w.isDeleted))
          PopupMenuItem(value: w.id, child: Text(w.name)),
      ],
      child: Chip(
        label: Text(selected == null ? 'Semua dompet' : selected.name),
      ),
    );
  }
}

class _CategoryFilterButton extends StatelessWidget {
  const _CategoryFilterButton({required this.controller});
  final LedgerController controller;

  @override
  Widget build(BuildContext context) {
    final selected = controller.filterCategoryId == null
        ? null
        : controller.categoryMap[controller.filterCategoryId!];

    return PopupMenuButton<String>(
      tooltip: 'Filter kategori',
      onSelected: (val) {
        if (val == '__all__') {
          controller.updateFilters(clearCategory: true);
        } else {
          controller.updateFilters(categoryId: val);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: '__all__', child: Text('Semua kategori')),
        for (final cat in controller.categories.where((c) => !c.isDeleted))
          PopupMenuItem(value: cat.id, child: Text(cat.name)),
      ],
      child: Chip(
        label: Text(selected == null ? 'Semua kategori' : selected.name),
      ),
    );
  }
}
