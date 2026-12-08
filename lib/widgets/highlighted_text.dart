import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class HighlightedText extends StatelessWidget {
  const HighlightedText({
    super.key,
    required this.text,
    this.query = '',
    this.style,
    this.maxLines,
    this.overflow,
    this.selectable = false,
  });

  final String text;
  final String query;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final rawStyle = style ?? DefaultTextStyle.of(context).style;
    final baseStyle = rawStyle.fontFamilyFallback == null
        ? rawStyle.copyWith(fontFamilyFallback: AppTheme.rareFontFallback)
        : rawStyle;
    final cleanQuery = query.trim();

    if (cleanQuery.isEmpty || text.isEmpty) {
      if (selectable) {
        return SelectableText(text, style: baseStyle);
      }
      return Text(
        text,
        style: baseStyle,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final spans = <InlineSpan>[];
    final lowerText = text.toLowerCase();
    final lowerQuery = cleanQuery.toLowerCase();
    int start = 0;

    while (true) {
      final index = lowerText.indexOf(lowerQuery, start);
      if (index < 0) {
        if (start < text.length) {
          spans.add(TextSpan(text: text.substring(start)));
        }
        break;
      }
      if (index > start) {
        spans.add(TextSpan(text: text.substring(start, index)));
      }
      spans.add(
        TextSpan(
          text: text.substring(index, index + cleanQuery.length),
          style: TextStyle(
            backgroundColor: palette.highlightBg,
            color: palette.highlightText,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      start = index + cleanQuery.length;
    }

    final rich = TextSpan(style: baseStyle, children: spans);
    if (selectable) {
      return SelectableText.rich(rich);
    }
    return Text.rich(
      rich,
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
    );
  }
}
