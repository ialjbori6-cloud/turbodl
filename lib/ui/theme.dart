import 'package:material_ui/material_ui.dart';

// ---------------------------------------------------------------- palette
// Dark, near-black surfaces with a warm orange accent — the Pulse-style
// look used across the app (sidebar, stats card, status bar, tiles).

const kAccent = Color(0xFFFFA51F);
const kAccentDeep = Color(0xFFFF8A00);
const kAccentSoft = Color(0xFFFFC94D);
const kOnAccent = Color(0xFF241503);

const kBgDark = Color(0xFF0B0B0E);
const kSidebarDark = Color(0xFF0E0E12);
const kCardDark = Color(0xFF15151A);
const kFieldDark = Color(0xFF17171D);
const kBorderDark = Color(0xFF26262E);
const kTextDark = Color(0xFFF3F3F5);
const kMutedDark = Color(0xFF8B8B96);

const kGreen = Color(0xFF33C481);

const kGradientOrange = LinearGradient(
  colors: [Color(0xFFFFBC3D), Color(0xFFFF8A00)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

BoxDecoration kCardDecoration(ColorScheme scheme, {bool selected = false}) =>
    BoxDecoration(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: selected ? kAccent.withValues(alpha: 0.45) : scheme.outlineVariant,
      ),
    );

// ----------------------------------------------------------------- theme

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kAccent,
    brightness: Brightness.light,
  ).copyWith(
    primary: const Color(0xFFD97706),
    secondary: kAccentDeep,
    surface: const Color(0xFFFAFAFC),
    surfaceContainerLow: Colors.white,
    surfaceContainer: const Color(0xFFF4F4F7),
    surfaceContainerHigh: const Color(0xFFEDEDF1),
    surfaceContainerHighest: const Color(0xFFE4E4EA),
    outline: const Color(0xFF77777F),
    outlineVariant: const Color(0xFFE4E4EA),
    tertiary: const Color(0xFFB48500),
  );
  return _base(scheme, scaffold: const Color(0xFFF7F7FA));
}

ThemeData buildDarkTheme() {
  const scheme = ColorScheme.dark(
    primary: kAccent,
    onPrimary: kOnAccent,
    secondary: kAccentDeep,
    onSecondary: kOnAccent,
    tertiary: kAccentSoft,
    error: Color(0xFFF06B62),
    surface: kBgDark,
    onSurface: kTextDark,
    surfaceContainerLowest: Color(0xFF101015),
    surfaceContainerLow: kCardDark,
    surfaceContainer: Color(0xFF1A1A20),
    surfaceContainerHigh: Color(0xFF1F1F26),
    surfaceContainerHighest: Color(0xFF26262E),
    outline: kMutedDark,
    outlineVariant: kBorderDark,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: kTextDark,
    onInverseSurface: kBgDark,
    inversePrimary: kAccentDeep,
  );
  return _base(scheme, scaffold: kBgDark);
}

ThemeData _base(ColorScheme scheme, {required Color scaffold}) {
  final dark = scheme.brightness == Brightness.dark;
  final border = scheme.outlineVariant;
  final fieldFill = dark ? kFieldDark : scheme.surfaceContainerLow;

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scaffold,
    canvasColor: scaffold,
    splashFactory: InkRipple.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: scaffold,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: fieldFill,
      hintStyle: TextStyle(color: scheme.outline, fontSize: 13.5),
      prefixIconColor: scheme.outline,
      suffixIconColor: scheme.outline,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kAccent, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kAccent,
        foregroundColor: kOnAccent,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: border),
        backgroundColor: dark ? const Color(0xFF17171D) : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: kAccent),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: scheme.outline),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: kAccent,
      linearTrackColor: dark ? kBorderDark : scheme.surfaceContainerHighest,
      circularTrackColor: dark ? kBorderDark : scheme.surfaceContainerHighest,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: kAccent,
      thumbColor: kAccent,
      overlayColor: kAccent.withValues(alpha: 0.18),
      inactiveTrackColor: dark ? kBorderDark : scheme.surfaceContainerHighest,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF1D1D24) : const Color(0xFF2B2B33),
      contentTextStyle: const TextStyle(color: kTextDark),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: border),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: dark ? const Color(0xFF1A1A21) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: border),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? kSidebarDark : Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: kAccent.withValues(alpha: 0.18),
      elevation: 0,
      height: 62,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? kAccent
                : scheme.outline,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? kAccent
                : scheme.outline,
          )),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(
            dark ? const Color(0xFF1A1A21) : Colors.white),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: border),
          ),
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.outline,
      textColor: scheme.onSurface,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: kAccent,
      unselectedLabelColor: scheme.outline,
      indicatorColor: kAccent,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? kAccent
              : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(kOnAccent),
      side: BorderSide(color: border),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color?>((states) =>
          states.contains(WidgetState.selected) ? kAccent : scheme.outline),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? kAccent
              : (dark ? kBorderDark : scheme.surfaceContainerHighest)),
      thumbColor: const WidgetStatePropertyAll(Colors.white),
    ),
  );
}
