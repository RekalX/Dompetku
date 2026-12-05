import 'package:material_ui/material_ui.dart';

import '../ledger_controller.dart';
import '../models/ledger_models.dart';
import '../theme/tokens.dart';
import 'ledger_charts.dart';
import 'quick_entry_sheet.dart';
import 'shared_widgets.dart';

class DashboardTab extends StatelessWidget {
  const DashboardTab({
    super.key,
    required this.controller,
    required this.onOpenHistory,
    required this.onOpenBudgets,
    required this.onOpenAccount,
  });

  final LedgerController controller;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenBudgets;
  final VoidCallback onOpenAccount;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final cashflow = controller.monthlyCashflow;
    final recentTx = controller.transactions
        .where((t) => !t.isDeleted)
        .take(5)
        .toList();
    final alertBudgets = controller.monthlyBudgets
        .where((b) => b.level != BudgetLevel.safe)
        .toList();

    return RefreshIndicator(
      color: c.accent,
      backgroundColor: c.paper,
      onRefresh: controller.syncNow,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          LedgerSpace.md,
          LedgerSpace.sm,
          LedgerSpace.md,
          96,
        ),
        children: [
          if (!controller.onboardingDismissed && controller.account == null) ...[
            _LocalFirstOnboardingBanner(
              onContinueLocal: controller.dismissOnboarding,
              onConnectCloud: onOpenAccount,
            ),
            const SizedBox(height: LedgerSpace.md),
          ],
          _NetBalanceSheet(controller: controller),
          const SizedBox(height: LedgerSpace.md),
          MonthSwitcherBar(
            yearMonth: controller.selectedMonth,
            onPrevious: () => controller.stepMonth(-1),
            onNext: () => controller.stepMonth(1),
          ),
          const SizedBox(height: LedgerSpace.sm),
          _CashflowStrip(
            controller: controller,
            income: cashflow.income,
            expense: cashflow.expense,
            net: cashflow.net,
          ),
          const SizedBox(height: LedgerSpace.lg),
          ExpenseDonutPanel(
            shares: controller.monthlyCategoryShares,
            controller: controller,
          ),
          const SizedBox(height: LedgerSpace.md),
          CashflowBarPanel(points: controller.sixMonthTrend),
          if (alertBudgets.isNotEmpty) ...[
            const SizedBox(height: LedgerSpace.lg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Anggaran mendekati atau lewat batas',
                    style: LedgerType.sectionHead(c),
                  ),
                ),
                TextButton(
                  onPressed: onOpenBudgets,
                  child: const Text('Kelola'),
                ),
              ],
            ),
            const SizedBox(height: LedgerSpace.xs),
            Container(
              decoration: BoxDecoration(
                color: c.paper,
                borderRadius: LedgerRadius.borderMd,
                border: Border.all(color: c.rule, width: 1),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < alertBudgets.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _CompactBudgetAlertRow(
                      progress: alertBudgets[i],
                      controller: controller,
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: LedgerSpace.lg),
          Row(
            children: [
              Expanded(
                child: Text('Transaksi terbaru', style: LedgerType.sectionHead(c)),
              ),
              if (recentTx.isNotEmpty)
                TextButton(
                  onPressed: onOpenHistory,
                  child: const Text('Lihat semua'),
                ),
            ],
          ),
          const SizedBox(height: LedgerSpace.xs),
          if (recentTx.isEmpty)
            LedgerEmptyState(
              title: 'Buku kas masih kosong',
              reason:
                  'Belum ada pemasukan atau pengeluaran yang dicatat di perangkat ini.',
              actionLabel: 'Catat transaksi pertama',
              onAction: () => showQuickEntrySheet(
                context,
                controller: controller,
              ),
            )
          else
            Material(
              color: c.paper,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: LedgerRadius.borderMd,
                side: BorderSide(color: c.rule, width: 1),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < recentTx.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    TransactionRowTile(
                      tx: recentTx[i],
                      controller: controller,
                      onTap: () => showQuickEntrySheet(
                        context,
                        controller: controller,
                        existing: recentTx[i],
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LocalFirstOnboardingBanner extends StatelessWidget {
  const _LocalFirstOnboardingBanner({
    required this.onContinueLocal,
    required this.onConnectCloud,
  });

  final VoidCallback onContinueLocal;
  final VoidCallback onConnectCloud;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    return Container(
      padding: const EdgeInsets.all(LedgerSpace.md),
      decoration: BoxDecoration(
        color: c.paper2,
        borderRadius: LedgerRadius.borderMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mulai langsung tanpa akun atau hubungkan ke cloud',
            style: LedgerType.sectionHead(c),
          ),
          const SizedBox(height: LedgerSpace.xxs),
          Text(
            'Semua catatan tersimpan instan di database lokal perangkat ini. '
            'Anda dapat menghubungkan akun Firebase kapan saja agar data ikut tersinkron.',
            style: LedgerType.label(c),
          ),
          const SizedBox(height: LedgerSpace.sm),
          Wrap(
            spacing: LedgerSpace.xs,
            runSpacing: LedgerSpace.xs,
            children: [
              FilledButton(
                onPressed: onContinueLocal,
                child: const Text('Lanjut tanpa akun'),
              ),
              OutlinedButton(
                onPressed: onConnectCloud,
                child: const Text('Masuk atau daftar cloud'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NetBalanceSheet extends StatelessWidget {
  const _NetBalanceSheet({required this.controller});
  final LedgerController controller;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final includedCount = controller.activeWallets
        .where((w) => w.includeInTotal)
        .length;

    return Container(
      padding: const EdgeInsets.all(LedgerSpace.md),
      decoration: BoxDecoration(
        color: c.paper2,
        borderRadius: LedgerRadius.borderMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total saldo bersih ($includedCount dompet dihitung)',
                  style: LedgerType.label(c),
                ),
              ),
              IconButton(
                onPressed: controller.togglePrivacyMode,
                tooltip: controller.privacyMode
                    ? 'Tampilkan nominal saldo'
                    : 'Sembunyikan nominal saldo',
                icon: Icon(
                  controller.privacyMode
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: c.ink,
                ),
              ),
            ],
          ),
          Text(
            controller.formatMoney(controller.netBalance),
            style: LedgerType.balanceHero(c),
          ),
          const SizedBox(height: LedgerSpace.sm),
          Wrap(
            spacing: LedgerSpace.xs,
            runSpacing: LedgerSpace.xs,
            children: [
              FilledButton.icon(
                onPressed: () => showQuickEntrySheet(
                  context,
                  controller: controller,
                  initialType: TxType.expense,
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Catat pengeluaran'),
              ),
              OutlinedButton.icon(
                onPressed: () => showQuickEntrySheet(
                  context,
                  controller: controller,
                  initialType: TxType.income,
                ),
                icon: const Icon(Icons.south_west, size: 16),
                label: const Text('Catat pemasukan'),
              ),
              OutlinedButton.icon(
                onPressed: () => showQuickEntrySheet(
                  context,
                  controller: controller,
                  initialType: TxType.transfer,
                ),
                icon: const Icon(Icons.swap_horiz_outlined, size: 18),
                label: const Text('Transfer'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CashflowStrip extends StatelessWidget {
  const _CashflowStrip({
    required this.controller,
    required this.income,
    required this.expense,
    required this.net,
  });

  final LedgerController controller;
  final int income;
  final int expense;
  final int net;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LedgerSpace.md,
        vertical: LedgerSpace.sm,
      ),
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: LedgerRadius.borderMd,
        border: Border.all(color: c.rule, width: 1),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _MetricColumn(
                label: 'Pemasukan',
                value: controller.formatMoney(income, showPlus: income > 0),
                valueColor: c.income,
              ),
            ),
            VerticalDivider(color: c.rule, width: LedgerSpace.md, thickness: 1),
            Expanded(
              child: _MetricColumn(
                label: 'Pengeluaran',
                value: controller.formatMoney(expense),
                valueColor: c.expense,
              ),
            ),
            VerticalDivider(color: c.rule, width: LedgerSpace.md, thickness: 1),
            Expanded(
              child: _MetricColumn(
                label: 'Arus kas bersih',
                value: controller.formatMoney(net, showPlus: net > 0),
                valueColor: net < 0 ? c.expense : c.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: LedgerType.caption(c)),
        const SizedBox(height: LedgerSpace.xxs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: LedgerType.figure(c, color: valueColor),
          ),
        ),
      ],
    );
  }
}

class _CompactBudgetAlertRow extends StatelessWidget {
  const _CompactBudgetAlertRow({
    required this.progress,
    required this.controller,
  });

  final BudgetProgress progress;
  final LedgerController controller;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final isOver = progress.level == BudgetLevel.exceeded;
    final barColor = isOver ? c.expense : c.warning;
    final name = progress.rule.isTotalBudget
        ? 'Total anggaran bulanan'
        : (progress.category?.name ?? 'Kategori');

    return Padding(
      padding: const EdgeInsets.all(LedgerSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(name, style: LedgerType.bodyStrong(c)),
              ),
              Text(
                '${progress.statusLabel} (${progress.percent}%)',
                style: LedgerType.caption(c, color: barColor),
              ),
            ],
          ),
          const SizedBox(height: LedgerSpace.xs),
          ClipRRect(
            borderRadius: LedgerRadius.borderXs,
            child: LinearProgressIndicator(
              value: (progress.percent / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: c.paper2,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          if (isOver) ...[
            const SizedBox(height: LedgerSpace.xxs),
            Text(
              'Kelebihan ${controller.formatMoney(progress.overAmount)} dari batas ${controller.formatMoney(progress.limit)}',
              style: LedgerType.caption(c, color: c.expense),
            ),
          ],
        ],
      ),
    );
  }
}
