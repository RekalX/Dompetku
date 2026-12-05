import 'package:material_ui/material_ui.dart';

import '../formatters.dart';
import '../ledger_controller.dart';
import '../models/ledger_models.dart';
import '../theme/tokens.dart';

class MonthSwitcherBar extends StatelessWidget {
  const MonthSwitcherBar({
    super.key,
    required this.yearMonth,
    required this.onPrevious,
    required this.onNext,
    this.trailing,
  });

  final String yearMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LedgerSpace.xs,
        vertical: LedgerSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: c.paper2,
        borderRadius: LedgerRadius.borderSm,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrevious,
            tooltip: 'Bulan sebelumnya',
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              LedgerFormat.yearMonthLabel(yearMonth),
              textAlign: TextAlign.center,
              style: LedgerType.sectionHead(c),
            ),
          ),
          IconButton(
            onPressed: onNext,
            tooltip: 'Bulan berikutnya',
            icon: const Icon(Icons.chevron_right),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class SyncStatusButton extends StatelessWidget {
  const SyncStatusButton({
    super.key,
    required this.controller,
    required this.onTap,
  });

  final LedgerController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final phase = controller.syncPhase;
    final hasAccount = controller.account != null;

    final (IconData icon, Color tone, String shortText) = switch (phase) {
      SyncPhase.syncing => (Icons.sync, c.accent, 'Menyinkronkan...'),
      SyncPhase.synced => (Icons.cloud_done_outlined, c.income, 'Tersinkron'),
      SyncPhase.offlinePending => (
          Icons.cloud_off_outlined,
          c.warning,
          'Offline (${controller.pendingOutboxCount})',
        ),
      SyncPhase.error => (
          Icons.error_outline,
          c.expense,
          ' tertunda (${controller.pendingOutboxCount})',
        ),
      SyncPhase.localOnly => (
          hasAccount ? Icons.cloud_queue : Icons.smartphone_outlined,
          c.inkMuted,
          'Lokal',
        ),
    };

    return Semantics(
      button: true,
      label: 'Status sinkronisasi: ${controller.syncStatusLabel}',
      child: InkWell(
        borderRadius: LedgerRadius.borderSm,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: LedgerSpace.minHit,
            minWidth: LedgerSpace.minHit,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: LedgerSpace.sm),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: tone),
                const SizedBox(width: LedgerSpace.xxs),
                Text(
                  shortText.trim(),
                  style: LedgerType.caption(c, color: c.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SwatchBadge extends StatelessWidget {
  const SwatchBadge({
    super.key,
    required this.colorHex,
    required this.iconKey,
    this.size = 36,
  });

  final String colorHex;
  final String iconKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final spec = LedgerSwatches.resolve(colorHex);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: spec.bg(brightness),
        borderRadius: LedgerRadius.borderSm,
      ),
      alignment: Alignment.center,
      child: Icon(
        LedgerIcons.resolve(iconKey),
        size: size * 0.52,
        color: spec.fg(brightness),
      ),
    );
  }
}

class LedgerEmptyState extends StatelessWidget {
  const LedgerEmptyState({
    super.key,
    required this.title,
    required this.reason,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String reason;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(LedgerSpace.lg),
      decoration: BoxDecoration(
        color: c.paper2,
        borderRadius: LedgerRadius.borderMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: LedgerType.sectionHead(c)),
          const SizedBox(height: LedgerSpace.xxs),
          Text(reason, style: LedgerType.label(c)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: LedgerSpace.md),
            FilledButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class LedgerErrorState extends StatelessWidget {
  const LedgerErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(LedgerSpace.lg),
        child: Container(
          padding: const EdgeInsets.all(LedgerSpace.lg),
          decoration: BoxDecoration(
            color: c.expenseSoft,
            borderRadius: LedgerRadius.borderMd,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Gagal membuka data', style: LedgerType.sectionHead(c)),
              const SizedBox(height: LedgerSpace.xs),
              Text(message, style: LedgerType.body(c)),
              const SizedBox(height: LedgerSpace.md),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Muat ulang buku kas'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TransactionRowTile extends StatelessWidget {
  const TransactionRowTile({
    super.key,
    required this.tx,
    required this.controller,
    required this.onTap,
    this.onDelete,
  });

  final LedgerTx tx;
  final LedgerController controller;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final wallet = controller.walletMap[tx.walletId];
    final targetWallet = tx.targetWalletId == null
        ? null
        : controller.walletMap[tx.targetWalletId!];
    final category = tx.categoryId == null
        ? null
        : controller.categoryMap[tx.categoryId!];

    final String title;
    final String colorHex;
    final String iconKey;
    final Color amountColor;
    final String signedAmount;

    switch (tx.txType) {
      case TxType.expense:
        title = category?.name ?? 'Pengeluaran';
        colorHex = category?.colorHex ?? '#B42318';
        iconKey = category?.iconKey ?? 'other';
        amountColor = c.expense;
        signedAmount = '-${controller.formatMoney(tx.amount)}';
      case TxType.income:
        title = category?.name ?? 'Pemasukan';
        colorHex = category?.colorHex ?? '#146C43';
        iconKey = category?.iconKey ?? 'salary';
        amountColor = c.income;
        signedAmount = controller.formatMoney(tx.amount, showPlus: true);
      case TxType.transfer:
        final src = wallet?.name ?? 'Dompet asal';
        final dst = targetWallet?.name ?? 'Dompet tujuan';
        title = 'Transfer $src ke $dst';
        colorHex = '#0E7490';
        iconKey = 'transfer';
        amountColor = c.ink;
        signedAmount = controller.formatMoney(tx.amount);
    }

    final subtitleParts = <String>[
      if (tx.txType != TxType.transfer && wallet != null) wallet.name,
      if (tx.note.isNotEmpty) tx.note,
      if (tx.txType == TxType.transfer && tx.feeAmount > 0)
        'Biaya admin ${controller.formatMoney(tx.feeAmount)}',
      LedgerFormat.timeOnly(tx.occurredAt),
    ];

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: LedgerSpace.md,
            vertical: LedgerSpace.sm,
          ),
          child: Row(
            children: [
              SwatchBadge(colorHex: colorHex, iconKey: iconKey, size: 38),
              const SizedBox(width: LedgerSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LedgerType.bodyStrong(c),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LedgerType.caption(c),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LedgerSpace.sm),
              Text(
                signedAmount,
                style: LedgerType.figure(c, color: amountColor),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: LedgerSpace.xxs),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Hapus transaksi',
                  icon: Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: c.inkMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
