import 'package:material_ui/material_ui.dart';

import '../ledger_controller.dart';
import '../models/ledger_models.dart';
import '../theme/tokens.dart';
import 'wallets_tab.dart';

class AccountSettingsTab extends StatefulWidget {
  const AccountSettingsTab({super.key, required this.controller});
  final LedgerController controller;

  @override
  State<AccountSettingsTab> createState() => _AccountSettingsTabState();
}

class _AccountSettingsTabState extends State<AccountSettingsTab> {
  bool _isRegisterMode = false;
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  bool _busyAuth = false;
  String? _authFeedback;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final name = _nameCtrl.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      setState(() => _authFeedback = 'Masukkan alamat email yang valid.');
      return;
    }
    if (pass.length < 6) {
      setState(() => _authFeedback = 'Kata sandi minimal 6 karakter.');
      return;
    }
    if (_isRegisterMode && name.isEmpty) {
      setState(() => _authFeedback = 'Masukkan nama panggilan Anda.');
      return;
    }

    setState(() {
      _busyAuth = true;
      _authFeedback = null;
    });

    try {
      if (_isRegisterMode) {
        await widget.controller.registerAccount(
          name: name,
          email: email,
          password: pass,
        );
      } else {
        await widget.controller.signInAccount(
          email: email,
          password: pass,
        );
      }
      _passCtrl.clear();
      setState(() => _busyAuth = false);
    } catch (e) {
      setState(() {
        _busyAuth = false;
        _authFeedback = e.toString().replaceFirst('Bad state: ', '');
      });
    }
  }

  Future<void> _confirmLogout() async {
    final ctrl = widget.controller;
    if (ctrl.pendingOutboxCount > 0) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Perubahan belum tersinkron'),
          content: Text(
            'Masih ada ${ctrl.pendingOutboxCount} perubahan lokal yang belum '
            'dikirim ke cloud. Sinkronkan dulu atau tetap keluar?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Tetap keluar'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }
    await ctrl.signOutAccount();
  }

  Future<void> _handleImportJson() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final res = await widget.controller.importFullJsonFromPicker();
      if (res == null) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Cadangan dipulihkan: ${res.wallets} dompet, '
            '${res.categories} kategori, ${res.transactions} transaksi, '
            '${res.budgets} anggaran.',
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengimpor JSON: $e')),
      );
    }
  }

  Future<void> _handleExportJson() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.controller.exportFullJson();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengekspor JSON: $e')),
      );
    }
  }

  Future<void> _handleExportCsv() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.controller.exportFilteredCsv();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengekspor CSV: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final ctrl = widget.controller;
    final acc = ctrl.account;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        LedgerSpace.md,
        LedgerSpace.sm,
        LedgerSpace.md,
        96,
      ),
      children: [
        Text('Akun dan sinkronisasi Firebase', style: LedgerType.sectionHead(c)),
        const SizedBox(height: LedgerSpace.xs),
        Container(
          padding: const EdgeInsets.all(LedgerSpace.md),
          decoration: BoxDecoration(
            borderRadius: LedgerRadius.borderMd,
            border: Border.all(color: c.rule, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    acc != null
                        ? Icons.verified_user_outlined
                        : Icons.smartphone_outlined,
                    size: 20,
                    color: acc != null ? c.income : c.inkMuted,
                  ),
                  const SizedBox(width: LedgerSpace.xs),
                  Expanded(
                    child: Text(
                      ctrl.syncStatusLabel,
                      style: LedgerType.bodyStrong(c),
                    ),
                  ),
                ],
              ),
              if (ctrl.syncErrorMessage != null) ...[
                const SizedBox(height: LedgerSpace.xs),
                Text(
                  ctrl.syncErrorMessage!,
                  style: LedgerType.caption(c, color: c.expense),
                ),
              ],
              const SizedBox(height: LedgerSpace.sm),
              if (acc != null) ...[
                Text(acc.displayName, style: LedgerType.bodyStrong(c)),
                Text(acc.email, style: LedgerType.label(c)),
                const SizedBox(height: LedgerSpace.md),
                Wrap(
                  spacing: LedgerSpace.xs,
                  runSpacing: LedgerSpace.xs,
                  children: [
                    FilledButton.icon(
                      onPressed: ctrl.syncPhase == SyncPhase.syncing
                          ? null
                          : ctrl.syncNow,
                      icon: const Icon(Icons.sync, size: 18),
                      label: Text(
                        ctrl.syncPhase == SyncPhase.syncing
                            ? 'Menyinkronkan...'
                            : 'Sinkronkan sekarang',
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _confirmLogout,
                      child: const Text('Keluar akun'),
                    ),
                  ],
                ),
              ] else if (!ctrl.cloud.isConfigured) ...[
                Container(
                  padding: const EdgeInsets.all(LedgerSpace.sm),
                  decoration: BoxDecoration(
                    color: c.paper2,
                    borderRadius: LedgerRadius.borderSm,
                  ),
                  child: Text(
                    ctrl.cloud.configNote ??
                        'Firebase belum dikonfigurasi pada build ini. Seluruh fitur buku kas lokal dan cadangan JSON/CSV tetap berjalan penuh.',
                    style: LedgerType.label(c, color: c.ink),
                  ),
                ),
              ] else ...[
                Wrap(
                  spacing: LedgerSpace.xs,
                  runSpacing: LedgerSpace.xs,
                  children: [
                    ChoiceChip(
                      label: const Text('Masuk'),
                      selected: !_isRegisterMode,
                      onSelected: (_) => setState(() {
                        _isRegisterMode = false;
                        _authFeedback = null;
                      }),
                    ),
                    ChoiceChip(
                      label: const Text('Daftar akun baru'),
                      selected: _isRegisterMode,
                      onSelected: (_) => setState(() {
                        _isRegisterMode = true;
                        _authFeedback = null;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: LedgerSpace.sm),
                if (_isRegisterMode) ...[
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama lengkap',
                      hintText: 'Nama Anda',
                    ),
                  ),
                  const SizedBox(height: LedgerSpace.sm),
                ],
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Alamat email',
                    hintText: 'nama@email.com',
                  ),
                ),
                const SizedBox(height: LedgerSpace.sm),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Kata sandi',
                    hintText: 'Minimal 6 karakter',
                  ),
                ),
                if (_authFeedback != null) ...[
                  const SizedBox(height: LedgerSpace.xs),
                  Text(
                    _authFeedback!,
                    style: LedgerType.label(c, color: c.expense),
                  ),
                ],
                const SizedBox(height: LedgerSpace.md),
                FilledButton(
                  onPressed: _busyAuth ? null : _submitAuth,
                  child: Text(
                    _busyAuth
                        ? 'Memproses...'
                        : (_isRegisterMode
                            ? 'Daftar dan sinkronkan data lokal'
                            : 'Masuk dan sinkronkan'),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: LedgerSpace.lg),
        Text('Tampilan dan format uang', style: LedgerType.sectionHead(c)),
        const SizedBox(height: LedgerSpace.xs),
        Container(
          padding: const EdgeInsets.all(LedgerSpace.md),
          decoration: BoxDecoration(
            borderRadius: LedgerRadius.borderMd,
            border: Border.all(color: c.rule, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tema aplikasi', style: LedgerType.caption(c)),
              const SizedBox(height: LedgerSpace.xs),
              Wrap(
                spacing: LedgerSpace.xs,
                runSpacing: LedgerSpace.xs,
                children: [
                  ChoiceChip(
                    label: const Text('Ikuti sistem'),
                    selected: ctrl.themeMode == ThemeMode.system,
                    onSelected: (_) => ctrl.setThemeMode(ThemeMode.system),
                  ),
                  ChoiceChip(
                    label: const Text('Terang'),
                    selected: ctrl.themeMode == ThemeMode.light,
                    onSelected: (_) => ctrl.setThemeMode(ThemeMode.light),
                  ),
                  ChoiceChip(
                    label: const Text('Gelap'),
                    selected: ctrl.themeMode == ThemeMode.dark,
                    onSelected: (_) => ctrl.setThemeMode(ThemeMode.dark),
                  ),
                ],
              ),
              const SizedBox(height: LedgerSpace.md),
              Text('Format mata uang Rupiah', style: LedgerType.caption(c)),
              const SizedBox(height: LedgerSpace.xs),
              Wrap(
                spacing: LedgerSpace.xs,
                runSpacing: LedgerSpace.xs,
                children: [
                  for (final pref in CurrencyFormatPref.values)
                    ChoiceChip(
                      label: Text(pref.example),
                      selected: ctrl.currencyPref == pref,
                      onSelected: (_) => ctrl.setCurrencyFormat(pref),
                    ),
                ],
              ),
              const SizedBox(height: LedgerSpace.xs),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Mode privasi nominal',
                  style: LedgerType.body(c),
                ),
                subtitle: Text(
                  'Sembunyikan angka saldo dan mutasi menjadi ${ctrl.currencyPref.prefix}••••••',
                  style: LedgerType.caption(c),
                ),
                value: ctrl.privacyMode,
                onChanged: (_) => ctrl.togglePrivacyMode(),
              ),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Kategori pemasukan dan pengeluaran',
                  style: LedgerType.body(c),
                ),
                subtitle: Text(
                  'Tambah, ubah, atau arsipkan kategori kustom',
                  style: LedgerType.caption(c),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showCategoryManagerSheet(
                  context,
                  controller: ctrl,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: LedgerSpace.lg),
        Text('Ekspor dan cadangan portabel', style: LedgerType.sectionHead(c)),
        const SizedBox(height: LedgerSpace.xs),
        Container(
          padding: const EdgeInsets.all(LedgerSpace.md),
          decoration: BoxDecoration(
            borderRadius: LedgerRadius.borderMd,
            border: Border.all(color: c.rule, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Unduh laporan CSV untuk dibuka di spreadsheet, atau simpan berkas JSON untuk mencadangkan seluruh dompet, kategori, transaksi, dan anggaran.',
                style: LedgerType.label(c),
              ),
              const SizedBox(height: LedgerSpace.md),
              OutlinedButton.icon(
                onPressed: _handleExportCsv,
                icon: const Icon(Icons.table_chart_outlined, size: 18),
                label: const Text('Ekspor transaksi ke CSV'),
              ),
              const SizedBox(height: LedgerSpace.xs),
              OutlinedButton.icon(
                onPressed: _handleExportJson,
                icon: const Icon(Icons.upload_file_outlined, size: 18),
                label: const Text('Ekspor cadangan lengkap JSON'),
              ),
              const SizedBox(height: LedgerSpace.xs),
              FilledButton.icon(
                onPressed: _handleImportJson,
                icon: const Icon(Icons.restore_page_outlined, size: 18),
                label: const Text('Impor cadangan JSON'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
