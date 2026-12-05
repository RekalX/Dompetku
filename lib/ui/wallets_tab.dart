import 'package:material_ui/material_ui.dart';

import '../formatters.dart';
import '../ledger_controller.dart';
import '../models/ledger_models.dart';
import '../theme/tokens.dart';
import 'quick_entry_sheet.dart';
import 'shared_widgets.dart';

class WalletsTab extends StatefulWidget {
  const WalletsTab({super.key, required this.controller});
  final LedgerController controller;

  @override
  State<WalletsTab> createState() => _WalletsTabState();
}

class _WalletsTabState extends State<WalletsTab> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final ctrl = widget.controller;
    final active = ctrl.activeWallets;
    final archived = ctrl.archivedWallets;
    final balances = ctrl.walletBalances;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        LedgerSpace.md,
        LedgerSpace.sm,
        LedgerSpace.md,
        96,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(LedgerSpace.md),
          decoration: BoxDecoration(
            color: c.paper2,
            borderRadius: LedgerRadius.borderMd,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total saldo bersih dompet aktif', style: LedgerType.label(c)),
              const SizedBox(height: LedgerSpace.xxs),
              Text(
                ctrl.formatMoney(ctrl.netBalance),
                style: LedgerType.balanceHero(c),
              ),
              const SizedBox(height: LedgerSpace.sm),
              Wrap(
                spacing: LedgerSpace.xs,
                runSpacing: LedgerSpace.xs,
                children: [
                  FilledButton.icon(
                    onPressed: () => showWalletEditorSheet(
                      context,
                      controller: ctrl,
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Tambah dompet'),
                  ),
                  OutlinedButton.icon(
                    onPressed: active.length < 2
                        ? null
                        : () => showQuickEntrySheet(
                              context,
                              controller: ctrl,
                              initialType: TxType.transfer,
                            ),
                    icon: const Icon(Icons.swap_horiz_outlined, size: 18),
                    label: const Text('Transfer saldo'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => showCategoryManagerSheet(
                      context,
                      controller: ctrl,
                    ),
                    icon: const Icon(Icons.category_outlined, size: 18),
                    label: const Text('Kelola kategori'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: LedgerSpace.lg),
        Text('Dompet aktif (${active.length})', style: LedgerType.sectionHead(c)),
        const SizedBox(height: LedgerSpace.xs),
        if (active.isEmpty)
          LedgerEmptyState(
            title: 'Belum ada dompet aktif',
            reason:
                'Tambahkan dompet tunai, rekening bank, atau e-wallet untuk mulai mencatat arus kas.',
            actionLabel: 'Tambah dompet pertama',
            onAction: () => showWalletEditorSheet(context, controller: ctrl),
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
                for (var i = 0; i < active.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _WalletRow(
                    wallet: active[i],
                    balance: balances[active[i].id] ?? active[i].initialBalance,
                    controller: ctrl,
                  ),
                ],
              ],
            ),
          ),
        if (archived.isNotEmpty) ...[
          const SizedBox(height: LedgerSpace.lg),
          InkWell(
            borderRadius: LedgerRadius.borderSm,
            onTap: () => setState(() => _showArchived = !_showArchived),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: LedgerSpace.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Dompet diarsipkan (${archived.length})',
                      style: LedgerType.sectionHead(c),
                    ),
                  ),
                  Icon(
                    _showArchived ? Icons.expand_less : Icons.expand_more,
                    color: c.inkMuted,
                  ),
                ],
              ),
            ),
          ),
          if (_showArchived)
            Material(
              color: c.paper,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: LedgerRadius.borderMd,
                side: BorderSide(color: c.rule, width: 1),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < archived.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _WalletRow(
                      wallet: archived[i],
                      balance:
                          balances[archived[i].id] ?? archived[i].initialBalance,
                      controller: ctrl,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _WalletRow extends StatelessWidget {
  const _WalletRow({
    required this.wallet,
    required this.balance,
    required this.controller,
  });

  final Wallet wallet;
  final int balance;
  final LedgerController controller;

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final inclusionText = wallet.includeInTotal
        ? 'Dihitung di total'
        : 'Dikecualikan dari total';

    return InkWell(
      onTap: () => showWalletEditorSheet(
        context,
        controller: controller,
        existing: wallet,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LedgerSpace.md,
          vertical: LedgerSpace.sm,
        ),
        child: Row(
          children: [
            SwatchBadge(
              colorHex: wallet.colorHex,
              iconKey: wallet.iconKey,
              size: 40,
            ),
            const SizedBox(width: LedgerSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(wallet.name, style: LedgerType.bodyStrong(c)),
                  const SizedBox(height: 2),
                  Text(
                    '${wallet.type.label}, $inclusionText',
                    style: LedgerType.caption(c),
                  ),
                ],
              ),
            ),
            const SizedBox(width: LedgerSpace.sm),
            Text(
              controller.formatMoney(balance),
              style: LedgerType.figure(
                c,
                color: balance < 0 ? c.expense : c.ink,
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Opsi dompet ${wallet.name}',
              onSelected: (action) {
                if (action == 'edit') {
                  showWalletEditorSheet(
                    context,
                    controller: controller,
                    existing: wallet,
                  );
                } else if (action == 'archive') {
                  controller.toggleWalletArchived(wallet);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('Ubah dompet')),
                PopupMenuItem(
                  value: 'archive',
                  child: Text(
                    wallet.isArchived ? 'Aktifkan kembali' : 'Arsipkan dompet',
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

Future<void> showWalletEditorSheet(
  BuildContext context, {
  required LedgerController controller,
  Wallet? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _WalletEditorSheet(
      controller: controller,
      existing: existing,
    ),
  );
}

class _WalletEditorSheet extends StatefulWidget {
  const _WalletEditorSheet({
    required this.controller,
    this.existing,
  });

  final LedgerController controller;
  final Wallet? existing;

  @override
  State<_WalletEditorSheet> createState() => _WalletEditorSheetState();
}

class _WalletEditorSheetState extends State<_WalletEditorSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _initialCtrl;
  late WalletType _type;
  late String _colorHex;
  late String _iconKey;
  late bool _includeInTotal;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _nameCtrl = TextEditingController(text: ex?.name ?? '');
    _initialCtrl = TextEditingController(
      text: ex != null ? ex.initialBalance.toString() : '0',
    );
    _type = ex?.type ?? WalletType.cash;
    _colorHex = ex?.colorHex ?? LedgerSwatches.all.first.hex;
    _iconKey = ex?.iconKey ?? _type.defaultIcon;
    _includeInTotal = ex?.includeInTotal ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _initialCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama dompet wajib diisi.');
      return;
    }
    final initial = LedgerFormat.parseDigitsToInt(_initialCtrl.text);
    await widget.controller.saveWallet(
      existingId: widget.existing?.id,
      name: name,
      type: _type,
      initialBalance: initial,
      colorHex: _colorHex,
      iconKey: _iconKey,
      includeInTotal: _includeInTotal,
      isArchived: widget.existing?.isArchived ?? false,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final brightness = Theme.of(context).brightness;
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
                    widget.existing == null ? 'Tambah dompet' : 'Ubah dompet',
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
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama dompet',
                hintText: 'Contoh: BCA Utama atau GoPay',
              ),
            ),
            const SizedBox(height: LedgerSpace.sm),
            Text('Tipe dompet', style: LedgerType.caption(c)),
            const SizedBox(height: LedgerSpace.xxs),
            Wrap(
              spacing: LedgerSpace.xs,
              runSpacing: LedgerSpace.xs,
              children: [
                for (final wt in WalletType.values)
                  ChoiceChip(
                    label: Text(wt.label),
                    selected: _type == wt,
                    onSelected: (_) {
                      setState(() {
                        _type = wt;
                        _iconKey = wt.defaultIcon;
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: LedgerSpace.sm),
            TextField(
              controller: _initialCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Saldo awal (Rupiah bulat)',
                hintText: '0',
              ),
            ),
            const SizedBox(height: LedgerSpace.sm),
            Text('Warna penanda', style: LedgerType.caption(c)),
            const SizedBox(height: LedgerSpace.xs),
            Wrap(
              spacing: LedgerSpace.xs,
              runSpacing: LedgerSpace.xs,
              children: [
                for (final sw in LedgerSwatches.all)
                  ChoiceChip(
                    avatar: CircleAvatar(
                      backgroundColor: sw.fg(brightness),
                      radius: 8,
                    ),
                    label: Text(sw.label),
                    selected: _colorHex.toUpperCase() == sw.hex,
                    onSelected: (_) => setState(() => _colorHex = sw.hex),
                  ),
              ],
            ),
            const SizedBox(height: LedgerSpace.xs),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Sertakan dalam total saldo bersih',
                style: LedgerType.body(c),
              ),
              subtitle: Text(
                'Nonaktifkan untuk tabungan terpisah yang tidak ingin digabung.',
                style: LedgerType.caption(c),
              ),
              value: _includeInTotal,
              onChanged: (val) => setState(() => _includeInTotal = val),
            ),
            if (_error != null) ...[
              Text(_error!, style: LedgerType.label(c, color: c.expense)),
              const SizedBox(height: LedgerSpace.xs),
            ],
            const SizedBox(height: LedgerSpace.sm),
            FilledButton(
              onPressed: _save,
              child: const Text('Simpan dompet'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showCategoryManagerSheet(
  BuildContext context, {
  required LedgerController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _CategoryManagerSheet(controller: controller),
  );
}

class _CategoryManagerSheet extends StatefulWidget {
  const _CategoryManagerSheet({required this.controller});
  final LedgerController controller;

  @override
  State<_CategoryManagerSheet> createState() => _CategoryManagerSheetState();
}

class _CategoryManagerSheetState extends State<_CategoryManagerSheet> {
  TxType _tabType = TxType.expense;
  final TextEditingController _nameCtrl = TextEditingController();
  String _selectedColor = LedgerSwatches.all.first.hex;
  String _selectedIcon = 'food';
  CategoryItem? _editing;
  String? _error;

  static const List<(String, String)> _iconOptions = [
    ('food', 'Makan'),
    ('transport', 'Transpor'),
    ('shopping', 'Belanja'),
    ('bills', 'Tagihan'),
    ('entertainment', 'Hiburan'),
    ('health', 'Kesehatan'),
    ('education', 'Pendidikan'),
    ('salary', 'Gaji'),
    ('business', 'Usaha'),
    ('investment', 'Investasi'),
    ('gift', 'Hadiah'),
    ('other', 'Lainnya'),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitCategory() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama kategori wajib diisi.');
      return;
    }
    await widget.controller.saveCategory(
      existingId: _editing?.id,
      name: name,
      txType: _tabType,
      colorHex: _selectedColor,
      iconKey: _selectedIcon,
      isDefault: _editing?.isDefault ?? false,
      isArchived: _editing?.isArchived ?? false,
    );
    setState(() {
      _nameCtrl.clear();
      _editing = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final brightness = Theme.of(context).brightness;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final list = widget.controller.categoriesForType(
          _tabType,
          includeArchived: true,
        );
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (context, scrollCtrl) {
              return ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(LedgerSpace.md),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Kelola kategori',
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
                  const SizedBox(height: LedgerSpace.xs),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Pengeluaran'),
                        selected: _tabType == TxType.expense,
                        onSelected: (_) => setState(() {
                          _tabType = TxType.expense;
                          _editing = null;
                          _nameCtrl.clear();
                        }),
                      ),
                      const SizedBox(width: LedgerSpace.xs),
                      ChoiceChip(
                        label: const Text('Pemasukan'),
                        selected: _tabType == TxType.income,
                        onSelected: (_) => setState(() {
                          _tabType = TxType.income;
                          _editing = null;
                          _nameCtrl.clear();
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: LedgerSpace.md),
                  Container(
                    padding: const EdgeInsets.all(LedgerSpace.md),
                    decoration: BoxDecoration(
                      color: c.paper2,
                      borderRadius: LedgerRadius.borderMd,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _editing == null
                              ? 'Tambah kategori kustom'
                              : 'Ubah kategori: ${_editing!.name}',
                          style: LedgerType.sectionHead(c),
                        ),
                        const SizedBox(height: LedgerSpace.xs),
                        TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nama kategori',
                            hintText: 'Contoh: Kopi atau Langganan Cloud',
                          ),
                        ),
                        const SizedBox(height: LedgerSpace.xs),
                        Wrap(
                          spacing: LedgerSpace.xs,
                          runSpacing: LedgerSpace.xs,
                          children: [
                            for (final sw in LedgerSwatches.all)
                              ChoiceChip(
                                avatar: CircleAvatar(
                                  backgroundColor: sw.fg(brightness),
                                  radius: 7,
                                ),
                                label: Text(sw.label),
                                selected:
                                    _selectedColor.toUpperCase() == sw.hex,
                                onSelected: (_) =>
                                    setState(() => _selectedColor = sw.hex),
                              ),
                          ],
                        ),
                        const SizedBox(height: LedgerSpace.xs),
                        Wrap(
                          spacing: LedgerSpace.xs,
                          runSpacing: LedgerSpace.xs,
                          children: [
                            for (final (key, lbl) in _iconOptions)
                              ChoiceChip(
                                avatar: Icon(
                                  LedgerIcons.resolve(key),
                                  size: 16,
                                ),
                                label: Text(lbl),
                                selected: _selectedIcon == key,
                                onSelected: (_) =>
                                    setState(() => _selectedIcon = key),
                              ),
                          ],
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: LedgerSpace.xs),
                          Text(
                            _error!,
                            style: LedgerType.label(c, color: c.expense),
                          ),
                        ],
                        const SizedBox(height: LedgerSpace.sm),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: _submitCategory,
                                child: Text(
                                  _editing == null
                                      ? 'Tambah kategori'
                                      : 'Simpan perubahan',
                                ),
                              ),
                            ),
                            if (_editing != null) ...[
                              const SizedBox(width: LedgerSpace.xs),
                              OutlinedButton(
                                onPressed: () => setState(() {
                                  _editing = null;
                                  _nameCtrl.clear();
                                }),
                                child: const Text('Batal'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: LedgerSpace.md),
                  Text(
                    'Daftar kategori (${list.length})',
                    style: LedgerType.sectionHead(c),
                  ),
                  const SizedBox(height: LedgerSpace.xs),
                  for (final cat in list) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: SwatchBadge(
                        colorHex: cat.colorHex,
                        iconKey: cat.iconKey,
                        size: 36,
                      ),
                      title: Text(cat.name, style: LedgerType.bodyStrong(c)),
                      subtitle: Text(
                        cat.isArchived
                            ? 'Diarsipkan'
                            : (cat.isDefault ? 'Kategori bawaan' : 'Kustom'),
                        style: LedgerType.caption(c),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () => setState(() {
                              _editing = cat;
                              _nameCtrl.text = cat.name;
                              _selectedColor = cat.colorHex;
                              _selectedIcon = cat.iconKey;
                            }),
                            tooltip: 'Ubah ${cat.name}',
                            icon: const Icon(Icons.edit_outlined, size: 20),
                          ),
                          IconButton(
                            onPressed: () =>
                                widget.controller.toggleCategoryArchived(cat),
                            tooltip: cat.isArchived
                                ? 'Aktifkan ${cat.name}'
                                : 'Arsipkan ${cat.name}',
                            icon: Icon(
                              cat.isArchived
                                  ? Icons.unarchive_outlined
                                  : Icons.archive_outlined,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }
}
