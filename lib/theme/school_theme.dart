import 'package:material_ui/material_ui.dart';

/// Central design tokens for Bandagiriya National School.
///
/// Identity: deep navy (primary) · pure white (surface) · elegant gold (accent)
/// with neutral greys for secondary text and dividers. Every screen reads colours
/// from [SchoolTheme] / [ThemeData] instead of hard-coded values.
abstract final class SchoolColors {
  // Brand
  static const Color navy = Color(0xFF0B1F3A);
  static const Color navyDeep = Color(0xFF071428);
  static const Color navyLight = Color(0xFF1E3A66);
  static const Color gold = Color(0xFFC9A227);
  static const Color goldLight = Color(0xFFE8C75A);
  static const Color goldDark = Color(0xFF9C7B14);

  // Surfaces
  static const Color white = Color(0xFFFFFFFF);
  static const Color offWhite = Color(0xFFF5F7FB);
  static const Color cardDark = Color(0xFF13253F);

  // Neutrals
  static const Color ink = Color(0xFF132238);
  static const Color grey700 = Color(0xFF4A5A70);
  static const Color grey500 = Color(0xFF7C8AA0);
  static const Color grey300 = Color(0xFFC9D2DE);
  static const Color grey200 = Color(0xFFE3E8EF);

  // Semantic
  static const Color success = Color(0xFF1F9D6A);
  static const Color warning = Color(0xFFE0932B);
  static const Color danger = Color(0xFFD1495B);
  static const Color info = Color(0xFF2D7DD2);

  // Gradients
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy, navyLight],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [goldDark, gold, goldLight, gold],
  );

  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [navyDeep, navy, Color(0xFF143057)],
  );
}

/// Typography hierarchy (one scale for the whole app).
abstract final class SchoolText {
  static const TextStyle display = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    height: 1.15,
  );
  static const TextStyle headline = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    height: 1.2,
  );
  static const TextStyle title = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
    height: 1.25,
  );
  static const TextStyle subtitle = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );
  static const TextStyle body = TextStyle(fontSize: 14, height: 1.45);
  static const TextStyle bodySmall = TextStyle(fontSize: 12.5, height: 1.4);
  static const TextStyle caption = TextStyle(fontSize: 11.5, height: 1.3);
  static const TextStyle overline = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.3,
    height: 1.2,
  );
}

/// Spacing and shape constants.
abstract final class SchoolSpace {
  static const double page = 18;
  static const double card = 16;
  static const double gap = 12;
  static const double radius = 18;
  static const double radiusLg = 24;
  static const double radiusSm = 12;
}

abstract final class SchoolTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final surface = isDark ? SchoolColors.cardDark : SchoolColors.white;
    final background = isDark ? SchoolColors.navyDeep : SchoolColors.offWhite;
    final onSurface = isDark ? const Color(0xFFEEF2F8) : SchoolColors.ink;
    final muted = isDark ? const Color(0xFFA9B6C8) : SchoolColors.grey700;
    final divider = isDark ? const Color(0xFF24406A) : SchoolColors.grey200;
    final primary = isDark ? const Color(0xFF5B9BFF) : SchoolColors.navy;
    final onPrimary = isDark ? SchoolColors.navyDeep : SchoolColors.white;
    final gold = isDark ? SchoolColors.goldLight : SchoolColors.gold;
    final inputFill = isDark ? const Color(0xFF0F2038) : SchoolColors.offWhite;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: isDark ? const Color(0xFF163A6B) : const Color(0xFFDCE7F5),
      onPrimaryContainer: isDark ? const Color(0xFFDCE7F5) : SchoolColors.navy,
      secondary: gold,
      onSecondary: SchoolColors.navyDeep,
      secondaryContainer: isDark ? const Color(0xFF3E3412) : const Color(0xFFFFF4D6),
      onSecondaryContainer: isDark ? SchoolColors.goldLight : SchoolColors.goldDark,
      surface: surface,
      onSurface: onSurface,
      surfaceContainerHighest: inputFill,
      onSurfaceVariant: muted,
      outline: divider,
      outlineVariant: divider,
      error: SchoolColors.danger,
      onError: SchoolColors.white,
      surfaceContainer: isDark ? const Color(0xFF112240) : const Color(0xFFEEF2F7),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      splashFactory: InkSparkle.splashFactory,
    );

    OutlineInputBorder inputBorder(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(SchoolSpace.radiusSm),
      borderSide: BorderSide(color: color, width: width),
    );

    return base.copyWith(
      textTheme: base.textTheme
          .apply(bodyColor: onSurface, displayColor: onSurface)
          .copyWith(
            displayLarge: SchoolText.display.copyWith(color: onSurface),
            headlineMedium: SchoolText.headline.copyWith(color: onSurface),
            titleLarge: SchoolText.title.copyWith(color: onSurface),
            titleMedium: SchoolText.subtitle.copyWith(color: onSurface),
            bodyLarge: SchoolText.body.copyWith(color: onSurface),
            bodyMedium: SchoolText.body.copyWith(color: muted),
            bodySmall: SchoolText.bodySmall.copyWith(color: muted),
            labelSmall: SchoolText.overline,
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? SchoolColors.navyDeep : SchoolColors.white,
        surfaceTintColor: Colors.transparent,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: SchoolText.title.copyWith(color: onSurface),
        iconTheme: IconThemeData(color: isDark ? gold : SchoolColors.navy),
        shape: Border(bottom: BorderSide(color: divider.withValues(alpha: 0.6))),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SchoolSpace.radius),
          side: BorderSide(color: divider),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: SchoolText.subtitle,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: SchoolText.subtitle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          side: BorderSide(color: divider, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: SchoolText.subtitle,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: SchoolText.subtitle,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: primary),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        extendedPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: SchoolText.body.copyWith(color: muted),
        labelStyle: SchoolText.bodySmall.copyWith(color: muted),
        floatingLabelStyle: SchoolText.bodySmall.copyWith(
          color: isDark ? SchoolColors.goldLight : SchoolColors.navy,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: isDark ? gold : SchoolColors.grey500,
        suffixIconColor: isDark ? gold : SchoolColors.grey500,
        border: inputBorder(divider, 1),
        enabledBorder: inputBorder(divider, 1),
        focusedBorder: inputBorder(gold, 1.5),
        errorBorder: inputBorder(SchoolColors.danger, 1.2),
        focusedErrorBorder: inputBorder(SchoolColors.danger, 1.2),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? onPrimary : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? gold : divider,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? gold
              : divider,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: gold,
        unselectedLabelColor: muted,
        indicatorColor: gold,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: SchoolText.caption.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: SchoolText.caption,
        dividerColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(color: divider, thickness: 1, space: 1),
      dividerColor: divider,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? SchoolColors.navy : SchoolColors.ink,
        contentTextStyle: SchoolText.bodySmall.copyWith(color: SchoolColors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SchoolSpace.radiusLg),
          side: BorderSide(color: divider),
        ),
        titleTextStyle: SchoolText.title,
        contentTextStyle: SchoolText.body,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(SchoolSpace.radiusLg)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: divider),
        ),
        textStyle: SchoolText.body,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: SchoolText.body,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: inputFill,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          border: inputBorder(divider, 1),
          enabledBorder: inputBorder(divider, 1),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: primary,
        textColor: onSurface,
        titleTextStyle: SchoolText.subtitle,
        subtitleTextStyle: SchoolText.bodySmall.copyWith(color: muted),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SchoolSpace.radiusSm)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: inputFill,
        side: BorderSide(color: divider),
        labelStyle: SchoolText.caption,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: gold),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: SchoolColors.ink,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: SchoolText.caption.copyWith(color: SchoolColors.white),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: gold,
        selectionColor: gold.withValues(alpha: 0.3),
        selectionHandleColor: gold,
      ),
    );
  }
}
