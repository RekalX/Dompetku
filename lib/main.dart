import 'package:material_ui/material_ui.dart';

import 'ledger_controller.dart';
import 'ledger_db.dart';
import 'theme/app_theme.dart';
import 'theme/tokens.dart';
import 'ui/account_settings_tab.dart';
import 'ui/budgets_tab.dart';
import 'ui/dashboard_tab.dart';
import 'ui/history_tab.dart';
import 'ui/quick_entry_sheet.dart';
import 'ui/shared_widgets.dart';
import 'ui/wallets_tab.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await LedgerDatabase.open();
  final controller = LedgerController(db: db);
  await controller.initialize();
  runApp(DompetkuApp(controller: controller));
}

class DompetkuApp extends StatelessWidget {
  const DompetkuApp({super.key, required this.controller});

  final LedgerController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Dompetku',
          debugShowCheckedModeBanner: false,
          themeMode: controller.themeMode,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: DompetkuShell(controller: controller),
        );
      },
    );
  }
}

class DompetkuShell extends StatefulWidget {
  const DompetkuShell({super.key, required this.controller});
  final LedgerController controller;

  @override
  State<DompetkuShell> createState() => _DompetkuShellState();
}

class _DompetkuShellState extends State<DompetkuShell> {
  int _tabIndex = 0;

  static const List<(IconData, IconData, String)> _destinations = [
    (Icons.receipt_outlined, Icons.receipt, 'Ringkasan'),
    (Icons.list_alt_outlined, Icons.list_alt, 'Riwayat'),
    (
      Icons.account_balance_wallet_outlined,
      Icons.account_balance_wallet,
      'Dompet',
    ),
    (Icons.pie_chart_outline, Icons.pie_chart, 'Anggaran'),
    (Icons.tune_outlined, Icons.tune, 'Akun'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = LedgerColors.of(context);
    final ctrl = widget.controller;

    if (ctrl.isLoading) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: c.accent, strokeWidth: 2.5),
                const SizedBox(height: LedgerSpace.md),
                Text(
                  'Memuat buku kas lokal...',
                  style: LedgerType.label(c, color: c.ink),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (ctrl.loadError != null) {
      return Scaffold(
        body: SafeArea(
          child: LedgerErrorState(
            message: ctrl.loadError!,
            onRetry: ctrl.initialize,
          ),
        ),
      );
    }

    final bodyContent = switch (_tabIndex) {
      0 => DashboardTab(
          controller: ctrl,
          onOpenHistory: () => setState(() => _tabIndex = 1),
          onOpenBudgets: () => setState(() => _tabIndex = 3),
          onOpenAccount: () => setState(() => _tabIndex = 4),
        ),
      1 => HistoryTab(controller: ctrl),
      2 => WalletsTab(controller: ctrl),
      3 => BudgetsTab(controller: ctrl),
      _ => AccountSettingsTab(controller: ctrl),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 700;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Dompetku'),
            actions: [
              SyncStatusButton(
                controller: ctrl,
                onTap: () {
                  if (ctrl.account != null) {
                    ctrl.syncNow();
                  } else {
                    setState(() => _tabIndex = 4);
                  }
                },
              ),
              const SizedBox(width: LedgerSpace.xs),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, thickness: 1, color: c.rule),
            ),
          ),
          body: SafeArea(
            top: false,
            child: useRail
                ? Row(
                    children: [
                      NavigationRail(
                        backgroundColor: c.paper,
                        indicatorColor: c.accentSoft,
                        selectedIndex: _tabIndex,
                        labelType: NavigationRailLabelType.all,
                        onDestinationSelected: (i) =>
                            setState(() => _tabIndex = i),
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: LedgerSpace.sm,
                          ),
                          child: FilledButton.icon(
                            onPressed: () => showQuickEntrySheet(
                              context,
                              controller: ctrl,
                            ),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Catat'),
                          ),
                        ),
                        destinations: [
                          for (final (icon, activeIcon, label) in _destinations)
                            NavigationRailDestination(
                              icon: Icon(icon),
                              selectedIcon: Icon(activeIcon, color: c.accent),
                              label: Text(label),
                            ),
                        ],
                      ),
                      VerticalDivider(width: 1, thickness: 1, color: c.rule),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 920),
                            child: bodyContent,
                          ),
                        ),
                      ),
                    ],
                  )
                : bodyContent,
          ),
          floatingActionButton: useRail
              ? null
              : FilledButton.icon(
                  onPressed: () => showQuickEntrySheet(
                    context,
                    controller: ctrl,
                  ),
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Catat'),
                ),
          bottomNavigationBar: useRail
              ? null
              : DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: c.rule, width: 1)),
                  ),
                  child: NavigationBar(
                    selectedIndex: _tabIndex,
                    onDestinationSelected: (i) => setState(() => _tabIndex = i),
                    destinations: [
                      for (final (icon, activeIcon, label) in _destinations)
                        NavigationDestination(
                          icon: Icon(icon),
                          selectedIcon: Icon(activeIcon),
                          label: label,
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
