import 'package:material_ui/material_ui.dart';

enum ReadingFontSize {
  small('小', 0.90),
  medium('中', 1.00),
  large('大', 1.18),
  extraLarge('特大', 1.35);

  const ReadingFontSize(this.label, this.scale);
  final String label;
  final double scale;

  static ReadingFontSize fromName(String? name) {
    return ReadingFontSize.values.firstWhere(
      (e) => e.name == name,
      orElse: () => ReadingFontSize.medium,
    );
  }
}

@immutable
class BencaoPalette extends ThemeExtension<BencaoPalette> {
  const BencaoPalette({
    required this.paperBg,
    required this.cardBg,
    required this.subtleCardBg,
    required this.border,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.cinnabar,
    required this.jade,
    required this.highlightBg,
    required this.highlightText,
    required this.tagBg,
    required this.isDark,
  });

  final Color paperBg;
  final Color cardBg;
  final Color subtleCardBg;
  final Color border;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkMuted;
  final Color cinnabar;
  final Color jade;
  final Color highlightBg;
  final Color highlightText;
  final Color tagBg;
  final bool isDark;

  static const light = BencaoPalette(
    paperBg: Color(0xFFF7F3EA),
    cardBg: Color(0xFFFDFBF7),
    subtleCardBg: Color(0xFFF1ECE1),
    border: Color(0xFFE8DFCE),
    inkPrimary: Color(0xFF231F1B),
    inkSecondary: Color(0xFF5E564D),
    inkMuted: Color(0xFF8C8275),
    cinnabar: Color(0xFF9E2A2B),
    jade: Color(0xFF2E5E52),
    highlightBg: Color(0xFFF3D58D),
    highlightText: Color(0xFF231F1B),
    tagBg: Color(0xFFEDE6D8),
    isDark: false,
  );

  static const dark = BencaoPalette(
    paperBg: Color(0xFF181715),
    cardBg: Color(0xFF22201D),
    subtleCardBg: Color(0xFF2A2723),
    border: Color(0xFF34302B),
    inkPrimary: Color(0xFFE8E1D5),
    inkSecondary: Color(0xFFA59C8F),
    inkMuted: Color(0xFF7D7469),
    cinnabar: Color(0xFFD46A6A),
    jade: Color(0xFF5C9B8A),
    highlightBg: Color(0xFF6B5320),
    highlightText: Color(0xFFFFF4D6),
    tagBg: Color(0xFF2F2B26),
    isDark: true,
  );

  @override
  BencaoPalette copyWith({
    Color? paperBg,
    Color? cardBg,
    Color? subtleCardBg,
    Color? border,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkMuted,
    Color? cinnabar,
    Color? jade,
    Color? highlightBg,
    Color? highlightText,
    Color? tagBg,
    bool? isDark,
  }) {
    return BencaoPalette(
      paperBg: paperBg ?? this.paperBg,
      cardBg: cardBg ?? this.cardBg,
      subtleCardBg: subtleCardBg ?? this.subtleCardBg,
      border: border ?? this.border,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      cinnabar: cinnabar ?? this.cinnabar,
      jade: jade ?? this.jade,
      highlightBg: highlightBg ?? this.highlightBg,
      highlightText: highlightText ?? this.highlightText,
      tagBg: tagBg ?? this.tagBg,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  BencaoPalette lerp(ThemeExtension<BencaoPalette>? other, double t) {
    if (other is! BencaoPalette) return this;
    return BencaoPalette(
      paperBg: Color.lerp(paperBg, other.paperBg, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      subtleCardBg: Color.lerp(subtleCardBg, other.subtleCardBg, t)!,
      border: Color.lerp(border, other.border, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      cinnabar: Color.lerp(cinnabar, other.cinnabar, t)!,
      jade: Color.lerp(jade, other.jade, t)!,
      highlightBg: Color.lerp(highlightBg, other.highlightBg, t)!,
      highlightText: Color.lerp(highlightText, other.highlightText, t)!,
      tagBg: Color.lerp(tagBg, other.tagBg, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension BencaoThemeContext on BuildContext {
  BencaoPalette get palette =>
      Theme.of(this).extension<BencaoPalette>() ?? BencaoPalette.light;
}

class AppTheme {
  static const List<String> rareFontFallback = ['BencaoRareFallback'];

  static ThemeData buildLightTheme() {
    const p = BencaoPalette.light;
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: p.paperBg,
      textTheme: baseTheme.textTheme.apply(
        fontFamilyFallback: rareFontFallback,
      ),
      primaryTextTheme: baseTheme.primaryTextTheme.apply(
        fontFamilyFallback: rareFontFallback,
      ),
      colorScheme: ColorScheme.light(
        primary: p.cinnabar,
        secondary: p.jade,
        surface: p.cardBg,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: p.inkPrimary,
        outline: p.border,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.paperBg,
        foregroundColor: p.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.inkPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          fontFamilyFallback: rareFontFallback,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: p.border, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.cardBg,
        indicatorColor: p.cinnabar.withValues(alpha: 0.12),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? p.cinnabar : p.inkSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? p.cinnabar : p.inkSecondary,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.tagBg,
        selectedColor: p.cinnabar.withValues(alpha: 0.14),
        side: BorderSide(color: p.border),
        labelStyle: TextStyle(
          color: p.inkPrimary,
          fontSize: 13,
          fontFamilyFallback: rareFontFallback,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      extensions: const [p],
    );
  }

  static ThemeData buildDarkTheme() {
    const p = BencaoPalette.dark;
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: p.paperBg,
      textTheme: baseTheme.textTheme.apply(
        fontFamilyFallback: rareFontFallback,
      ),
      primaryTextTheme: baseTheme.primaryTextTheme.apply(
        fontFamilyFallback: rareFontFallback,
      ),
      colorScheme: ColorScheme.dark(
        primary: p.cinnabar,
        secondary: p.jade,
        surface: p.cardBg,
        onPrimary: Color(0xFF181715),
        onSecondary: Color(0xFF181715),
        onSurface: p.inkPrimary,
        outline: p.border,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.paperBg,
        foregroundColor: p.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.inkPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          fontFamilyFallback: rareFontFallback,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: p.border, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.cardBg,
        indicatorColor: p.cinnabar.withValues(alpha: 0.18),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? p.cinnabar : p.inkSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? p.cinnabar : p.inkSecondary,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.tagBg,
        selectedColor: p.cinnabar.withValues(alpha: 0.22),
        side: BorderSide(color: p.border),
        labelStyle: TextStyle(
          color: p.inkPrimary,
          fontSize: 13,
          fontFamilyFallback: rareFontFallback,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      extensions: const [p],
    );
  }
}
