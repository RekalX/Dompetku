import 'package:material_ui/material_ui.dart';

import '../calc_evaluator.dart';
import '../formatters.dart';
import '../ledger_controller.dart';
import '../models/ledger_models.dart';
import '../theme/tokens.dart';

Future<void> showQuickEntrySheet(
  BuildContext context, {
  required LedgerController controller,
  LedgerTx? existing,
  TxType initialType = TxType.expense,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final deleted = await showModalBottomSheet<LedgerTx>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => QuickEntrySheet(
      controller: controller,
      existing: existing,
      initialType: existing?.txType ?? initialType,
    ),
  );

  if (deleted != null) {
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Transaksi dihapus.'),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () {
            controller.restoreTransaction(deleted);
          },
        ),
      ),
    );
  }
}

class QuickEntrySheet extends StatefulWidget {
  const QuickEntrySheet({
    super.key,
    required this.controller,
    this.existing,
    this.initialType = TxType.expense,
  });

  final LedgerController controller;
  final LedgerTx? existing;
  final TxType initialType;

  @override
  State<QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends State<QuickEntrySheet> {
  late TxType _txType;
  late CalcPadState _calc;
  late TextEditingController _noteCtrl;
  late TextEditingController _feeCtrl;
  late DateTime _occurredAt;
  String? _walletId;
  String? _targetWalletId;
  String? _categoryId;
  String? _validationError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _txType = ex?.txType ?? widget.initialType;
    _calc = CalcPadState(
      expression: ex != null ? ex.amount.toString() : '',
    );
    _noteCtrl = TextEditingController(text: ex?.note ?? '');
    _feeCtrl = TextEditingController(
      text: ex != null && ex.feeAmount > 0 ? ex.feeAmount.toString() : '',
    );
    _occurredAt = ex != null
        ? DateTime.fromMillisecondsSinceEpoch(ex.occurredAt)
        : DateTime.now();

    final wallets = widget.controller.activeWallets;
    _walletId = ex?.walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
    if (wallets.length > 1) {
      _targetWalletId = ex?.targetWalletId ??
          wallets.firstWhere((w) => w.id != _walletId, orElse: () => wallets.last).id;
    } else {
      _targetWalletId = ex?.targetWalletId;
    }
    _syncDefaultCategory(ex?.categoryId);
  }

  void _syncDefaultCategory([String? preferred]) {
    if (_txType == TxType.transfer) {
      _categoryId = null;
      return;
    }
    final cats = widget.controller.categoriesForType(_txType);
    if (preferred != null && cats.any((c) => c.id == preferred)) {
      _categoryId = preferred;
    } else {
      _categoryId = cats.isNotEmpty ? cats.first.id : null;
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _feeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurredAt),
    );
    if (!mounted) return;
    setState(() {
      _occurredAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime?.hour ?? _occurredAt.hour,
        pickedTime?.minute ?? _occurredAt.minute,
      );
    });
  }

  Future<void> _handleSave() async {
    final amount = _calc.evaluate();
    if (amount <= 0) {
      setState(() => _validationError = 'Masukkan nominal lebih dari Rp 0.');
      return;
    }
    if (_walletId == null) {
      setState(
        () => _validationError = 'Tambahkan minimal satu dompet aktif dulu.',
      );
      return;
    }
    if (_txType == TxType.transfer) {
      if (_targetWalletId == null || _targetWalletId == _walletId) {
        setState(
          () => _validationError =
              'Pilih dompet tujuan yang berbeda dari dompet asal.',
        );
        return;
      }
    } else if (_categoryId == null) {
      setState(() => _validationError = 'Pilih satu kategori transaksi.');
      return;
    }

    setState(() {
      _saving = true;
      _validationError = null;
    });

    try {
      final fee = _txType == TxType.transfer
          ? LedgerFormat.parseDigitsToInt(_feeCtrl.text)
          : 0;
      await widget.controller.saveTransaction(
        existingId: widget.existing?.id,
        txType: _txType,
        amount: amount,
        feeAmount: fee,
        walletId: _walletId!,
        targetWalletId: _targetWalletId,
        categoryId: _categoryId,
        occurredAt: _occurredAt,
        note: _noteCtrl.text,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() {
        _saving = false;
        _validationError = e.toString();
      });
    }
  }

  Future<void> _handleDelete() async {
    final ex = widget.existing;
    if (ex == null) return;
    await widget.controller.deleteTransaction(ex);
    if (mounted) {
      Navigator.of(context).pop(ex);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final brightness = Theme.of(context).brightness;
    final wallets = widget.controller.activeWallets;
    final cats = _txType == TxType.transfer
        ? const <CategoryItem>[]
        : widget.controller.categoriesForType(_txType);
    final evaluated = _calc.evaluate();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            LedgerSpace.md,
            LedgerSpace.sm,
            LedgerSpace.md,
            LedgerSpace.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? 'Catat transaksi'
                          : 'Ubah transaksi',
                      style: LedgerType.titleScreen(c),
                    ),
                  ),
                  if (widget.existing != null)
                    IconButton(
                      onPressed: _saving ? null : _handleDelete,
                      tooltip: 'Hapus transaksi ini',
                      icon: Icon(Icons.delete_outline, color: c.expense),
                    ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Tutup lembar catat',
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: LedgerSpace.xs),
              _TypeSelectorRow(
                selected: _txType,
                onChanged: (next) {
                  setState(() {
                    _txType = next;
                    _validationError = null;
                    _syncDefaultCategory();
                  });
                },
              ),
              const SizedBox(height: LedgerSpace.sm),
              // Placed in the upper half so system keyboard never hides the note field.
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _noteCtrl,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Catatan singkat (opsional)',
                        hintText: 'Contoh: Makan siang warteg',
                      ),
                    ),
                  ),
                  const SizedBox(width: LedgerSpace.xs),
                  OutlinedButton.icon(
                    onPressed: _pickDateTime,
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text(LedgerFormat.timeOnly(_occurredAt.millisecondsSinceEpoch)),
                  ),
                ],
              ),
              const SizedBox(height: LedgerSpace.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LedgerSpace.md,
                  vertical: LedgerSpace.sm,
                ),
                decoration: BoxDecoration(
                  color: c.paper2,
                  borderRadius: LedgerRadius.borderMd,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            LedgerFormat.shortDateTime(
                              _occurredAt.millisecondsSinceEpoch,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LedgerType.caption(c),
                          ),
                        ),
                        if (_calc.hasOperator) ...[
                          const SizedBox(width: LedgerSpace.xs),
                          Flexible(
                            child: Text(
                              '= ${LedgerFormat.rupiah(evaluated, pref: widget.controller.currencyPref)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: LedgerType.caption(c, color: c.accent),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: LedgerSpace.xxs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${widget.controller.currencyPref.prefix}${_calc.formattedExpression()}',
                        textAlign: TextAlign.right,
                        style: LedgerType.balanceHero(c),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: LedgerSpace.sm),
              if (wallets.isEmpty)
                Text(
                  'Belum ada dompet aktif. Buka tab Dompet untuk membuat dompet.',
                  style: LedgerType.label(c, color: c.expense),
                )
              else ...[
                Text(
                  _txType == TxType.transfer ? 'Dompet asal' : 'Dompet',
                  style: LedgerType.caption(c),
                ),
                const SizedBox(height: LedgerSpace.xxs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final w in wallets)
                        Padding(
                          padding: const EdgeInsets.only(right: LedgerSpace.xs),
                          child: ChoiceChip(
                            label: Text(w.name),
                            selected: _walletId == w.id,
                            onSelected: (_) {
                              setState(() {
                                _walletId = w.id;
                                if (_targetWalletId == w.id) {
                                  final alt = wallets
                                      .where((item) => item.id != w.id)
                                      .toList();
                                  _targetWalletId =
                                      alt.isNotEmpty ? alt.first.id : null;
                                }
                              });
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (_txType == TxType.transfer) ...[
                const SizedBox(height: LedgerSpace.xs),
                Text('Dompet tujuan', style: LedgerType.caption(c)),
                const SizedBox(height: LedgerSpace.xxs),
                if (wallets.length < 2)
                  Text(
                    'Transfer membutuhkan minimal dua dompet aktif.',
                    style: LedgerType.label(c, color: c.warning),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final w in wallets)
                          if (w.id != _walletId)
                            Padding(
                              padding:
                                  const EdgeInsets.only(right: LedgerSpace.xs),
                              child: ChoiceChip(
                                label: Text(w.name),
                                selected: _targetWalletId == w.id,
                                onSelected: (_) {
                                  setState(() => _targetWalletId = w.id);
                                },
                              ),
                            ),
                      ],
                    ),
                  ),
                const SizedBox(height: LedgerSpace.xs),
                TextField(
                  controller: _feeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Biaya admin transfer (opsional, Rupiah)',
                    hintText: '0',
                  ),
                ),
              ] else ...[
                const SizedBox(height: LedgerSpace.xs),
                Text('Kategori (ketuk sekali)', style: LedgerType.caption(c)),
                const SizedBox(height: LedgerSpace.xxs),
                SizedBox(
                  height: 86,
                  child: GridView.builder(
                    scrollDirection: Axis.horizontal,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: LedgerSpace.xs,
                      crossAxisSpacing: LedgerSpace.xs,
                      childAspectRatio: 0.34,
                    ),
                    itemCount: cats.length,
                    itemBuilder: (context, idx) {
                      final cat = cats[idx];
                      final selected = cat.id == _categoryId;
                      final spec = LedgerSwatches.resolve(cat.colorHex);
                      return InkWell(
                        borderRadius: LedgerRadius.borderSm,
                        onTap: () => setState(() => _categoryId = cat.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: LedgerSpace.xs,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? c.accentSoft : c.paper,
                            borderRadius: LedgerRadius.borderSm,
                            border: Border.all(
                              color: selected ? c.accent : c.rule,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                LedgerIcons.resolve(cat.iconKey),
                                size: 18,
                                color: spec.fg(brightness),
                              ),
                              const SizedBox(width: LedgerSpace.xxs),
                              Expanded(
                                child: Text(
                                  cat.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: selected
                                      ? LedgerType.labelStrong(c)
                                      : LedgerType.label(c, color: c.ink),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              if (_validationError != null) ...[
                const SizedBox(height: LedgerSpace.xs),
                Text(
                  _validationError!,
                  style: LedgerType.label(c, color: c.expense),
                ),
              ],
              const SizedBox(height: LedgerSpace.sm),
              _CalculatorPad(
                onDigit: (d) => setState(() {
                  _validationError = null;
                  _calc = _calc.appendDigits(d);
                }),
                onOperator: (op) => setState(() {
                  _calc = _calc.appendOperator(op);
                }),
                onBackspace: () => setState(() {
                  _calc = _calc.backspace();
                }),
                onClear: () => setState(() {
                  _calc = _calc.clear();
                }),
                onEquals: () => setState(() {
                  _calc = _calc.commitEquals();
                }),
              ),
              const SizedBox(height: LedgerSpace.sm),
              FilledButton(
                onPressed: _saving ? null : _handleSave,
                child: Text(
                  _saving
                      ? 'Menyimpan...'
                      : (widget.existing == null
                          ? 'Simpan transaksi'
                          : 'Simpan perubahan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeSelectorRow extends StatelessWidget {
  const _TypeSelectorRow({
    required this.selected,
    required this.onChanged,
  });

  final TxType selected;
  final ValueChanged<TxType> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    return Container(
      padding: const EdgeInsets.all(LedgerSpace.xxs),
      decoration: BoxDecoration(
        color: c.paper2,
        borderRadius: LedgerRadius.borderSm,
      ),
      child: Row(
        children: [
          for (final item in TxType.values)
            Expanded(
              child: InkWell(
                borderRadius: LedgerRadius.borderXs,
                onTap: () => onChanged(item),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 42),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected == item ? c.paper : LedgerSpace.clear,
                      borderRadius: LedgerRadius.borderXs,
                      border: selected == item
                          ? Border.all(color: c.rule, width: 1)
                          : null,
                    ),
                    child: Text(
                      item.label,
                      style: selected == item
                          ? LedgerType.labelStrong(c)
                          : LedgerType.label(c),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CalculatorPad extends StatelessWidget {
  const _CalculatorPad({
    required this.onDigit,
    required this.onOperator,
    required this.onBackspace,
    required this.onClear,
    required this.onEquals,
  });

  final ValueChanged<String> onDigit;
  final ValueChanged<String> onOperator;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onEquals;

  @override
  Widget build(BuildContext context) {
    final rows = <List<_PadKeySpec>>[
      [
        _PadKeySpec('7', () => onDigit('7')),
        _PadKeySpec('8', () => onDigit('8')),
        _PadKeySpec('9', () => onDigit('9')),
        _PadKeySpec(
          'Hapus',
          onBackspace,
          icon: Icons.backspace_outlined,
          isAction: true,
        ),
      ],
      [
        _PadKeySpec('4', () => onDigit('4')),
        _PadKeySpec('5', () => onDigit('5')),
        _PadKeySpec('6', () => onDigit('6')),
        _PadKeySpec('+', () => onOperator('+'), isAction: true),
      ],
      [
        _PadKeySpec('1', () => onDigit('1')),
        _PadKeySpec('2', () => onDigit('2')),
        _PadKeySpec('3', () => onDigit('3')),
        _PadKeySpec('-', () => onOperator('-'), isAction: true),
      ],
      [
        _PadKeySpec('C', onClear, isAction: true),
        _PadKeySpec('0', () => onDigit('0')),
        _PadKeySpec('000', () => onDigit('000')),
        _PadKeySpec('=', onEquals, isAction: true),
      ],
    ];

    return Column(
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) const SizedBox(height: LedgerSpace.xxs),
          Row(
            children: [
              for (var k = 0; k < rows[r].length; k++) ...[
                if (k > 0) const SizedBox(width: LedgerSpace.xxs),
                Expanded(child: _PadButton(spec: rows[r][k])),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _PadKeySpec {
  const _PadKeySpec(
    this.label,
    this.onTap, {
    this.icon,
    this.isAction = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool isAction;
}

class _PadButton extends StatelessWidget {
  const _PadButton({required this.spec});
  final _PadKeySpec spec;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    return Semantics(
      button: true,
      label: 'Tombol kalkulator ${spec.label}',
      child: Material(
        color: spec.isAction ? c.paper2 : c.paper,
        shape: RoundedRectangleBorder(
          borderRadius: LedgerRadius.borderSm,
          side: BorderSide(color: c.rule, width: 1),
        ),
        child: InkWell(
          borderRadius: LedgerRadius.borderSm,
          onTap: spec.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: LedgerSpace.minHit),
            child: Center(
              child: spec.icon != null
                  ? Icon(spec.icon, size: 20, color: c.ink)
                  : Text(
                      spec.label,
                      style: LedgerType.figure(
                        c,
                        color: spec.isAction ? c.accent : c.ink,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
