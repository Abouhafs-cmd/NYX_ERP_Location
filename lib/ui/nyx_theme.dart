import 'package:material_ui/material_ui.dart';

/// Palette commune à tous les écrans NYX.
abstract final class NyxColors {
  static const background = Color(0xFFEAF0F8);
  static const backgroundEnd = Color(0xFFDCE8F5);
  static const surface = Color(0xFFFFFFFF);
  static const raised = Color(0xFFF1F6FC);
  static const selected = Color(0xFFD5E5FA);
  static const field = Color(0xFFFAFCFF);
  static const border = Color(0xFFBAC9DB);
  static const outline = Color(0xFF667F9D);
  static const text = Color(0xFF13253D);
  static const muted = Color(0xFF405873);
  static const accent = Color(0xFF164BA1);
  static const action = Color(0xFF2057C6);
  static const onAction = Color(0xFFFFFFFF);
  static const green = Color(0xFF0D5C40);
  static const greenSurface = Color(0xFFD9F3E7);
  static const amber = Color(0xFF754700);
  static const amberSurface = Color(0xFFF8EACE);
  static const red = Color(0xFF98233A);
  static const redSurface = Color(0xFFFBE4E9);
  static const neutralSurface = Color(0xFFD1DEEB);
  // Bandeaux et notifications contrastés sur le thème clair.
  static const header = Color(0xFF142B49);
  static const hero = Color(0xFF0B1426);
  static const heroBorder = Color(0xFF34516F);
  static const heroText = Color(0xFFF1F6FF);
  static const heroAccent = Color(0xFFADE0FF);
  // Fonds opaques pour les notifications avec texte blanc.
  static const errorToast = Color(0xFF963748);
  static const successToast = Color(0xFF17654C);
}

abstract final class NyxTheme {
  static final ColorScheme _scheme = ColorScheme.fromSeed(
    seedColor: NyxColors.action,
    brightness: Brightness.light,
  ).copyWith(
    primary: NyxColors.accent,
    onPrimary: NyxColors.onAction,
    primaryContainer: NyxColors.selected,
    onPrimaryContainer: NyxColors.text,
    secondary: NyxColors.accent,
    onSecondary: NyxColors.onAction,
    secondaryContainer: NyxColors.selected,
    onSecondaryContainer: NyxColors.text,
    surface: NyxColors.surface,
    onSurface: NyxColors.text,
    onSurfaceVariant: NyxColors.muted,
    surfaceContainerLowest: NyxColors.background,
    surfaceContainerLow: NyxColors.surface,
    surfaceContainer: NyxColors.raised,
    surfaceContainerHigh: const Color(0xFFDDE9F5),
    surfaceContainerHighest: const Color(0xFFD1E0EF),
    outline: NyxColors.outline,
    outlineVariant: NyxColors.border,
    error: NyxColors.red,
    onError: NyxColors.onAction,
    errorContainer: NyxColors.redSurface,
    onErrorContainer: NyxColors.red,
  );

  static OutlineInputBorder _fieldBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  static final _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    colorScheme: _scheme,
    scaffoldBackgroundColor: NyxColors.background,
    dividerColor: NyxColors.border,
    cardColor: NyxColors.surface,
    appBarTheme: const AppBarThemeData(
      backgroundColor: NyxColors.header,
      foregroundColor: NyxColors.heroText,
      iconTheme: IconThemeData(color: NyxColors.heroText),
      actionsIconTheme: IconThemeData(color: NyxColors.heroText),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 66,
      titleSpacing: 20,
      titleTextStyle: TextStyle(
        color: NyxColors.heroText, fontSize: 20, fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardThemeData(
      color: NyxColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
      shadowColor: const Color(0x22142B49),
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: NyxColors.border),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: NyxColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: NyxColors.border),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      textColor: NyxColors.text,
      iconColor: NyxColors.accent,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      titleTextStyle: TextStyle(
        color: NyxColors.text, fontSize: 15, fontWeight: FontWeight.w600,
      ),
      subtitleTextStyle: TextStyle(color: NyxColors.muted, fontSize: 13),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: NyxColors.field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: const TextStyle(color: NyxColors.muted, fontSize: 14),
      labelStyle: const TextStyle(color: NyxColors.muted),
      floatingLabelStyle: const TextStyle(color: NyxColors.accent),
      prefixIconColor: NyxColors.accent,
      suffixIconColor: NyxColors.muted,
      errorStyle: const TextStyle(color: NyxColors.red),
      errorMaxLines: 3,
      border: _fieldBorder(NyxColors.outline),
      enabledBorder: _fieldBorder(NyxColors.outline),
      focusedBorder: _fieldBorder(NyxColors.accent, 1.7),
      disabledBorder: _fieldBorder(NyxColors.border),
      errorBorder: _fieldBorder(NyxColors.red),
      focusedErrorBorder: _fieldBorder(NyxColors.red, 1.7),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: NyxColors.action,
        foregroundColor: NyxColors.onAction,
        disabledBackgroundColor: NyxColors.neutralSurface,
        disabledForegroundColor: NyxColors.muted,
        minimumSize: const Size(64, 46),
        elevation: 0,
        shape: _buttonShape,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: NyxColors.action,
        foregroundColor: NyxColors.onAction,
        disabledBackgroundColor: NyxColors.neutralSurface,
        disabledForegroundColor: NyxColors.muted,
        minimumSize: const Size(64, 46),
        shape: _buttonShape,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: NyxColors.accent,
        backgroundColor: NyxColors.field,
        minimumSize: const Size(64, 44),
        side: const BorderSide(color: NyxColors.outline),
        shape: _buttonShape,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: NyxColors.accent,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: _buttonShape,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: NyxColors.surface,
      selectedColor: NyxColors.selected,
      labelStyle: const TextStyle(color: NyxColors.text, fontSize: 13),
      side: const BorderSide(color: NyxColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: NyxColors.header,
      contentTextStyle: TextStyle(color: NyxColors.heroText),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: const DividerThemeData(color: NyxColors.border, thickness: 1),
  );
}
