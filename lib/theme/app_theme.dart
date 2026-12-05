import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light, LedgerColors.light);
  static ThemeData dark() => _build(Brightness.dark, LedgerColors.dark);

  static ThemeData _build(Brightness brightness, LedgerColors c) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.accentInk,
      primaryContainer: c.accentSoft,
      onPrimaryContainer: c.ink,
      secondary: c.ink,
      onSecondary: c.paper,
      secondaryContainer: c.paper2,
      onSecondaryContainer: c.ink,
      tertiary: c.income,
      onTertiary: c.paper,
      error: c.expense,
      onError: c.paper,
      errorContainer: c.expenseSoft,
      onErrorContainer: c.ink,
      surface: c.paper,
      onSurface: c.ink,
      onSurfaceVariant: c.inkMuted,
      outline: c.rule,
      outlineVariant: c.rule,
      shadow: c.scrim,
      scrim: c.scrim,
      inverseSurface: c.ink,
      onInverseSurface: c.paper,
      inversePrimary: c.accentSoft,
    );

    final overlay = SystemUiOverlayStyle(
      statusBarColor: LedgerSpace.clear,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: c.paper,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.paper,
      canvasColor: c.paper,
      dividerColor: c.rule,
      focusColor: c.accentSoft,
      hoverColor: c.paper2,
      highlightColor: c.paper3,
      splashFactory: NoSplash.splashFactory,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.paper,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: overlay,
        titleTextStyle: LedgerType.titleScreen(c),
      ),
      dividerTheme: DividerThemeData(
        color: c.rule,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: c.paper,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: LedgerRadius.borderMd,
          side: BorderSide(color: c.rule, width: 1),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.paper,
        surfaceTintColor: c.paper,
        modalBackgroundColor: c.paper,
        modalBarrierColor: c.scrim,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(LedgerRadius.lg),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.paper,
        surfaceTintColor: c.paper,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: LedgerRadius.borderLg,
          side: BorderSide(color: c.rule, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.ink,
        contentTextStyle: LedgerType.label(c, color: c.paper),
        actionTextColor: c.accentSoft,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: LedgerRadius.borderSm,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.paper,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: LedgerSpace.md,
          vertical: LedgerSpace.sm,
        ),
        labelStyle: LedgerType.label(c),
        hintStyle: LedgerType.label(c),
        errorStyle: LedgerType.caption(c, color: c.expense),
        enabledBorder: OutlineInputBorder(
          borderRadius: LedgerRadius.borderSm,
          borderSide: BorderSide(color: c.rule, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: LedgerRadius.borderSm,
          borderSide: BorderSide(color: c.focus, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: LedgerRadius.borderSm,
          borderSide: BorderSide(color: c.expense, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: LedgerRadius.borderSm,
          borderSide: BorderSide(color: c.expense, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.accentInk,
          disabledBackgroundColor: c.paper3,
          disabledForegroundColor: c.inkMuted,
          elevation: 0,
          minimumSize: const Size(LedgerSpace.minHit, LedgerSpace.minHit),
          padding: const EdgeInsets.symmetric(
            horizontal: LedgerSpace.md,
            vertical: LedgerSpace.sm,
          ),
          textStyle: LedgerType.labelStrong(c, color: c.accentInk),
          shape: const RoundedRectangleBorder(
            borderRadius: LedgerRadius.borderSm,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          disabledForegroundColor: c.inkMuted,
          elevation: 0,
          minimumSize: const Size(LedgerSpace.minHit, LedgerSpace.minHit),
          padding: const EdgeInsets.symmetric(
            horizontal: LedgerSpace.md,
            vertical: LedgerSpace.sm,
          ),
          side: BorderSide(color: c.rule, width: 1),
          textStyle: LedgerType.labelStrong(c),
          shape: const RoundedRectangleBorder(
            borderRadius: LedgerRadius.borderSm,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(LedgerSpace.minHit, LedgerSpace.minHit),
          padding: const EdgeInsets.symmetric(
            horizontal: LedgerSpace.sm,
            vertical: LedgerSpace.xs,
          ),
          textStyle: LedgerType.labelStrong(c),
          shape: const RoundedRectangleBorder(
            borderRadius: LedgerRadius.borderSm,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(LedgerSpace.minHit, LedgerSpace.minHit),
          shape: const RoundedRectangleBorder(
            borderRadius: LedgerRadius.borderSm,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.paper,
        selectedColor: c.accentSoft,
        disabledColor: c.paper2,
        side: BorderSide(color: c.rule, width: 1),
        shape: const RoundedRectangleBorder(
          borderRadius: LedgerRadius.borderXs,
        ),
        labelStyle: LedgerType.label(c, color: c.ink),
        secondaryLabelStyle: LedgerType.labelStrong(c, color: c.ink),
        checkmarkColor: c.accent,
        padding: const EdgeInsets.symmetric(
          horizontal: LedgerSpace.xs,
          vertical: LedgerSpace.xxs,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.paper,
        indicatorColor: c.accentSoft,
        elevation: 0,
        height: 64,
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: LedgerRadius.borderSm,
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return LedgerType.caption(c, color: c.ink).copyWith(
              fontWeight: FontWeight.w600,
            );
          }
          return LedgerType.caption(c, color: c.inkMuted);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: c.accent, size: 22);
          }
          return IconThemeData(color: c.inkMuted, size: 22);
        }),
      ),
    );
  }
}
