import 'package:material_ui/material_ui.dart';

import '../formatters.dart';
import '../ledger_controller.dart';
import '../models/ledger_models.dart';
import '../theme/tokens.dart';
import 'shared_widgets.dart';

class BudgetsTab extends StatelessWidget {
  const BudgetsTab({super.key, required this.controller});
  final LedgerController controller;

  Future<void> _copyPrevious(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final count = await controller.copyPreviousMonthBudgets();
    if (count == 0) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Tidak ditemukan konfigurasi anggaran pada bulan sebelumnya.'),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text('$count aturan anggaran disalin ke periode ini.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final items = controller.monthlyBudgets;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        LedgerSpace.md,
        LedgerSpace.sm,
        LedgerSpace.md,
        96,
      ),
      children: [
        MonthSwitcherBar(
          yearMonth: controller.selectedMonth,
          onPrevious: () => controller.stepMonth(-1),
          onNext: () => controller.stepMonth(1),
        ),
        const SizedBox(height: LedgerSpace.sm),
        Wrap(
          spacing: LedgerSpace.xs,
          runSpacing: LedgerSpace.xs,
          children: [
            FilledButton.icon(
              onPressed: () => _showBudgetEditor(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Atur batas anggaran'),
            ),
            OutlinedButton.icon(
              onPressed: () => _copyPrevious(context),
              icon: const Icon(Icons.content_copy_outlined, size: 18),
              label: const Text('Salin dari bulan lalu'),
            ),
          ],
        ),
        const SizedBox(height: LedgerSpace.md),
        if (items.isEmpty)
          LedgerEmptyState(
            title: 'Belum ada anggaran untuk bulan ini',
            reason:
                'Tetapkan batas pengeluaran total atau per kategori untuk memantau penggunaan anggaran (< 75% Aman, 75% s/d 99% Waspada, >= 100% Melebihi batas).',
            actionLabel: 'Buat anggaran bulan ini',
            onAction: () => _showBudgetEditor(context),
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
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _BudgetProgressTile(
                    progress: items[i],
                    controller: controller,
                    onEdit: () => _showBudgetEditor(
                      context,
                      initialCategoryId: items[i].rule.categoryId,
                      initialLimit: items[i].limit,
                    ),
                    onDelete: () => controller.removeBudget(items[i].rule.id),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _showBudgetEditor(
    BuildContext context, {
    String? initialCategoryId,
    int? initialLimit,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _BudgetEditorSheet(
        controller: controller,
        initialCategoryId: initialCategoryId,
        initialLimit: initialLimit,
      ),
    );
  }
}

class _BudgetProgressTile extends StatelessWidget {
  const _BudgetProgressTile({
    required this.progress,
    required this.controller,
    required this.onEdit,
    required this.onDelete,
  });

  final BudgetProgress progress;
  final LedgerController controller;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final tone = switch (progress.level) {
      BudgetLevel.safe => c.income,
      BudgetLevel.warning => c.warning,
      BudgetLevel.exceeded => c.expense,
    };
    final title = progress.rule.isTotalBudget
        ? 'Total pengeluaran bulanan'
        : (progress.category?.name ?? 'Kategori pengeluaran');

    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.all(LedgerSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (progress.category != null) ...[
                  SwatchBadge(
                    colorHex: progress.category!.colorHex,
                    iconKey: progress.category!.iconKey,
                    size: 32,
                  ),
                  const SizedBox(width: LedgerSpace.xs),
                ],
                Expanded(
                  child: Text(title, style: LedgerType.bodyStrong(c)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LedgerSpace.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: switch (progress.level) {
                      BudgetLevel.safe => c.incomeSoft,
                      BudgetLevel.warning => c.warningSoft,
                      BudgetLevel.exceeded => c.expenseSoft,
                    },
                    borderRadius: LedgerRadius.borderXs,
                  ),
                  child: Text(
                    '${progress.statusLabel}, ${progress.percent}%',
                    style: LedgerType.caption(c, color: tone),
                  ),
                ),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Hapus anggaran $title',
                  icon: Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: c.inkMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: LedgerSpace.xs),
            ClipRRect(
              borderRadius: LedgerRadius.borderXs,
              child: LinearProgressIndicator(
                value: (progress.percent / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: c.paper2,
                valueColor: AlwaysStoppedAnimation<Color>(tone),
              ),
            ),
            const SizedBox(height: LedgerSpace.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Terpakai ${controller.formatMoney(progress.spent)} dari ${controller.formatMoney(progress.limit)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LedgerType.caption(c),
                  ),
                ),
                const SizedBox(width: LedgerSpace.xs),
                Text(
                  progress.overAmount > 0
                      ? 'Lebih ${controller.formatMoney(progress.overAmount)}'
                      : 'Sisa ${controller.formatMoney(progress.remaining)}',
                  style: LedgerType.caption(
                    c,
                    color: progress.overAmount > 0 ? c.expense : c.ink,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetEditorSheet extends StatefulWidget {
  const _BudgetEditorSheet({
    required this.controller,
    this.initialCategoryId,
    this.initialLimit,
  });

  final LedgerController controller;
  final String? initialCategoryId;
  final int? initialLimit;

  @override
  State<_BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends State<_BudgetEditorSheet> {
  late String _categoryId;
  late final TextEditingController _limitCtrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.initialCategoryId ?? '';
    _limitCtrl = TextEditingController(
      text: widget.initialLimit != null ? widget.initialLimit.toString() : '',
    );
  }

  @override
  void dispose() {
    _limitCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final limit = LedgerFormat.parseDigitsToInt(_limitCtrl.text);
    if (limit <= 0) {
      setState(() => _error = 'Masukkan batas anggaran lebih dari Rp 0.');
      return;
    }
    await widget.controller.saveBudget(
      categoryId: _categoryId,
      limitAmount: limit,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final expenseCats = widget.controller.categoriesForType(TxType.expense);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(LedgerSpace.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Atur anggaran ${LedgerFormat.yearMonthLabel(widget.controller.selectedMonth)}',
                    style: LedgerType.titleScreen(c),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Tutup',
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: LedgerSpace.sm),
            Text('Cakupan anggaran', style: LedgerType.caption(c)),
            const SizedBox(height: LedgerSpace.xs),
            Wrap(
              spacing: LedgerSpace.xs,
              runSpacing: LedgerSpace.xs,
              children: [
                ChoiceChip(
                  label: const Text('Total bulanan'),
                  selected: _categoryId.isEmpty,
                  onSelected: (_) => setState(() => _categoryId = ''),
                ),
                for (final cat in expenseCats)
                  ChoiceChip(
                    label: Text(cat.name),
                    selected: _categoryId == cat.id,
                    onSelected: (_) => setState(() => _categoryId = cat.id),
                  ),
              ],
            ),
            const SizedBox(height: LedgerSpace.md),
            TextField(
              controller: _limitCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Batas pengeluaran bulanan (Rupiah)',
                hintText: 'Contoh: 2500000',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: LedgerSpace.xs),
              Text(_error!, style: LedgerType.label(c, color: c.expense)),
            ],
            const SizedBox(height: LedgerSpace.md),
            FilledButton(
              onPressed: _save,
              child: const Text('Simpan anggaran'),
            ),
          ],
        ),
      ),
    );
  }
}
