/* Hallmark · scope: app · genre: modern-minimal · theme: Utilitarian Ledger (by request) · posture: Restrained · v2.0.0 */
/* Hallmark · pre-emit critique: P5 H5 E5 S5 R5 V4 · cut card shadows, decorative trend badges, and gradient headers so Rupiah figures sit flat on ledger paper */

import 'package:material_ui/material_ui.dart';

@immutable
class LedgerColors extends ThemeExtension<LedgerColors> {
  const LedgerColors({
    required this.paper,
    required this.paper2,
    required this.paper3,
    required this.rule,
    required this.ink,
    required this.inkMuted,
    required this.accent,
    required this.accentInk,
    required this.accentSoft,
    required this.focus,
    required this.income,
    required this.incomeSoft,
    required this.expense,
    required this.expenseSoft,
    required this.warning,
    required this.warningSoft,
    required this.scrim,
  });

  final Color paper;
  final Color paper2;
  final Color paper3;
  final Color rule;
  final Color ink;
  final Color inkMuted;
  final Color accent;
  final Color accentInk;
  final Color accentSoft;
  final Color focus;
  final Color income;
  final Color incomeSoft;
  final Color expense;
  final Color expenseSoft;
  final Color warning;
  final Color warningSoft;
  final Color scrim;

  static const light = LedgerColors(
    paper: Color(0xFFF7F6F2),
    paper2: Color(0xFFEEECE6),
    paper3: Color(0xFFE3E0D7),
    rule: Color(0xFFD5D1C6),
    ink: Color(0xFF161C19),
    inkMuted: Color(0xFF49544E),
    accent: Color(0xFF0F766E),
    accentInk: Color(0xFFF5FAF8),
    accentSoft: Color(0xFFD7ECE9),
    focus: Color(0xFF0D6B63),
    income: Color(0xFF146C43),
    incomeSoft: Color(0xFFD9EFE3),
    expense: Color(0xFFB42318),
    expenseSoft: Color(0xFFF9DFDC),
    warning: Color(0xFF8F5300),
    warningSoft: Color(0xFFF8E9CC),
    scrim: Color(0x73161C19),
  );

  static const dark = LedgerColors(
    paper: Color(0xFF121715),
    paper2: Color(0xFF1A211E),
    paper3: Color(0xFF242D29),
    rule: Color(0xFF2E3A35),
    ink: Color(0xFFEDF2EF),
    inkMuted: Color(0xFFA3B3AC),
    accent: Color(0xFF2DD4BF),
    accentInk: Color(0xFF0B221F),
    accentSoft: Color(0xFF163834),
    focus: Color(0xFF5EEAD4),
    income: Color(0xFF4ADE80),
    incomeSoft: Color(0xFF153524),
    expense: Color(0xFFF87171),
    expenseSoft: Color(0xFF3B1A1A),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0xFF3A2B10),
    scrim: Color(0x99090D0B),
  );

  static LedgerColors of(BuildContext context) {
    return Theme.of(context).extension<LedgerColors>() ?? light;
  }

  @override
  LedgerColors copyWith({
    Color? paper,
    Color? paper2,
    Color? paper3,
    Color? rule,
    Color? ink,
    Color? inkMuted,
    Color? accent,
    Color? accentInk,
    Color? accentSoft,
    Color? focus,
    Color? income,
    Color? incomeSoft,
    Color? expense,
    Color? expenseSoft,
    Color? warning,
    Color? warningSoft,
    Color? scrim,
  }) {
    return LedgerColors(
      paper: paper ?? this.paper,
      paper2: paper2 ?? this.paper2,
      paper3: paper3 ?? this.paper3,
      rule: rule ?? this.rule,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      accent: accent ?? this.accent,
      accentInk: accentInk ?? this.accentInk,
      accentSoft: accentSoft ?? this.accentSoft,
      focus: focus ?? this.focus,
      income: income ?? this.income,
      incomeSoft: incomeSoft ?? this.incomeSoft,
      expense: expense ?? this.expense,
      expenseSoft: expenseSoft ?? this.expenseSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  LedgerColors lerp(ThemeExtension<LedgerColors>? other, double t) {
    if (other is! LedgerColors) return this;
    return LedgerColors(
      paper: Color.lerp(paper, other.paper, t)!,
      paper2: Color.lerp(paper2, other.paper2, t)!,
      paper3: Color.lerp(paper3, other.paper3, t)!,
      rule: Color.lerp(rule, other.rule, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeSoft: Color.lerp(incomeSoft, other.incomeSoft, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseSoft: Color.lerp(expenseSoft, other.expenseSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

abstract final class LedgerSpace {
  static const Color clear = Color(0x00000000);
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 40;
  static const double xxl = 64;
  static const double minHit = 48;
}

abstract final class LedgerRadius {
  static const double xs = 4;
  static const double sm = 6;
  static const double md = 10;
  static const double lg = 14;

  static const BorderRadius borderXs = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius borderSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius borderMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius borderLg = BorderRadius.all(Radius.circular(lg));
}

abstract final class LedgerMotion {
  static const Duration micro = Duration(milliseconds: 120);
  static const Duration short = Duration(milliseconds: 220);

  static Duration resolve(BuildContext context, Duration normal) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Duration.zero;
    }
    return normal;
  }
}

abstract final class LedgerType {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle balanceHero(LedgerColors c) => TextStyle(
        fontSize: 30,
        height: 1.15,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w600,
        color: c.ink,
        fontFeatures: tabular,
      );

  static TextStyle titleScreen(LedgerColors c) => TextStyle(
        fontSize: 20,
        height: 1.25,
        letterSpacing: -0.2,
        fontWeight: FontWeight.w600,
        color: c.ink,
      );

  static TextStyle sectionHead(LedgerColors c) => TextStyle(
        fontSize: 16,
        height: 1.35,
        fontWeight: FontWeight.w600,
        color: c.ink,
      );

  static TextStyle body(LedgerColors c) => TextStyle(
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w400,
        color: c.ink,
      );

  static TextStyle bodyStrong(LedgerColors c) => TextStyle(
        fontSize: 16,
        height: 1.45,
        fontWeight: FontWeight.w600,
        color: c.ink,
      );

  static TextStyle figure(LedgerColors c, {Color? color}) => TextStyle(
        fontSize: 16,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: color ?? c.ink,
        fontFeatures: tabular,
      );

  static TextStyle figureLarge(LedgerColors c, {Color? color}) => TextStyle(
        fontSize: 24,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: color ?? c.ink,
        fontFeatures: tabular,
      );

  static TextStyle label(LedgerColors c, {Color? color}) => TextStyle(
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w400,
        color: color ?? c.inkMuted,
      );

  static TextStyle labelStrong(LedgerColors c, {Color? color}) => TextStyle(
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: color ?? c.ink,
      );

  static TextStyle caption(LedgerColors c, {Color? color}) => TextStyle(
        fontSize: 12.5,
        height: 1.35,
        fontWeight: FontWeight.w400,
        color: color ?? c.inkMuted,
        fontFeatures: tabular,
      );
}

class SwatchSpec {
  const SwatchSpec({
    required this.hex,
    required this.label,
    required this.lightFg,
    required this.lightBg,
    required this.darkFg,
    required this.darkBg,
  });

  final String hex;
  final String label;
  final Color lightFg;
  final Color lightBg;
  final Color darkFg;
  final Color darkBg;

  Color fg(Brightness brightness) =>
      brightness == Brightness.dark ? darkFg : lightFg;

  Color bg(Brightness brightness) =>
      brightness == Brightness.dark ? darkBg : lightBg;
}

abstract final class LedgerSwatches {
  static const List<SwatchSpec> all = [
    SwatchSpec(
      hex: '#0F766E',
      label: 'Zamrud',
      lightFg: Color(0xFF0F766E),
      lightBg: Color(0xFFD7ECE9),
      darkFg: Color(0xFF2DD4BF),
      darkBg: Color(0xFF163834),
    ),
    SwatchSpec(
      hex: '#1D4ED8',
      label: 'Kobalt',
      lightFg: Color(0xFF1D4ED8),
      lightBg: Color(0xFFDCE6FB),
      darkFg: Color(0xFF60A5FA),
      darkBg: Color(0xFF17294A),
    ),
    SwatchSpec(
      hex: '#8F5300',
      label: 'Oker',
      lightFg: Color(0xFF8F5300),
      lightBg: Color(0xFFF8E9CC),
      darkFg: Color(0xFFFBBF24),
      darkBg: Color(0xFF3A2B10),
    ),
    SwatchSpec(
      hex: '#B42318',
      label: 'Bata',
      lightFg: Color(0xFFB42318),
      lightBg: Color(0xFFF9DFDC),
      darkFg: Color(0xFFF87171),
      darkBg: Color(0xFF3B1A1A),
    ),
    SwatchSpec(
      hex: '#146C43',
      label: 'Daun',
      lightFg: Color(0xFF146C43),
      lightBg: Color(0xFFD9EFE3),
      darkFg: Color(0xFF4ADE80),
      darkBg: Color(0xFF153524),
    ),
    SwatchSpec(
      hex: '#9A3412',
      label: 'Terakota',
      lightFg: Color(0xFF9A3412),
      lightBg: Color(0xFFF7E2D8),
      darkFg: Color(0xFFFB923C),
      darkBg: Color(0xFF3C2014),
    ),
    SwatchSpec(
      hex: '#0E7490',
      label: 'Samudra',
      lightFg: Color(0xFF0E7490),
      lightBg: Color(0xFFD8EEF3),
      darkFg: Color(0xFF38BDF8),
      darkBg: Color(0xFF14313B),
    ),
    SwatchSpec(
      hex: '#3F4945',
      label: 'Arang',
      lightFg: Color(0xFF3F4945),
      lightBg: Color(0xFFE3E5E2),
      darkFg: Color(0xFFC5D0CB),
      darkBg: Color(0xFF28302D),
    ),
  ];

  static SwatchSpec resolve(String? hex) {
    if (hex == null || hex.isEmpty) return all.first;
    final upper = hex.toUpperCase();
    for (final item in all) {
      if (item.hex == upper) return item;
    }
    return all.first;
  }
}

abstract final class LedgerIcons {
  static const Map<String, IconData> registry = {
    'wallet': Icons.account_balance_wallet_outlined,
    'cash': Icons.payments_outlined,
    'bank': Icons.account_balance_outlined,
    'card': Icons.credit_card_outlined,
    'food': Icons.restaurant_outlined,
    'transport': Icons.directions_bus_outlined,
    'shopping': Icons.shopping_bag_outlined,
    'bills': Icons.receipt_long_outlined,
    'entertainment': Icons.movie_outlined,
    'health': Icons.medical_services_outlined,
    'education': Icons.school_outlined,
    'fee': Icons.percent_outlined,
    'salary': Icons.work_outline,
    'bonus': Icons.redeem_outlined,
    'business': Icons.storefront_outlined,
    'investment': Icons.show_chart,
    'gift': Icons.card_giftcard_outlined,
    'transfer': Icons.swap_horiz_outlined,
    'other': Icons.category_outlined,
  };

  static IconData resolve(String key) {
    return registry[key] ?? Icons.category_outlined;
  }
}
