import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';

Future<void> showReadingSettingsSheet(BuildContext context, AppState appState) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.palette.cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final palette = context.palette;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: palette.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '阅读排版设置',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: palette.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '正文字号',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: palette.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: ReadingFontSize.values.map((size) {
                      final selected = appState.fontSize == size;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => appState.setFontSize(size),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? palette.cinnabar.withValues(alpha: 0.12)
                                    : palette.subtleCardBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selected
                                      ? palette.cinnabar
                                      : palette.border,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '文',
                                    style: TextStyle(
                                      fontSize: 15 * size.scale,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? palette.cinnabar
                                          : palette.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    size.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: selected
                                          ? palette.cinnabar
                                          : palette.inkSecondary,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '阅读主题',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: palette.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _ThemeOptionButton(
                          title: '宣纸护眼（日间）',
                          icon: Icons.wb_sunny_outlined,
                          previewColor: const Color(0xFFF7F3EA),
                          textColor: const Color(0xFF231F1B),
                          selected: !appState.isDarkMode,
                          onTap: () => appState.setDarkMode(false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ThemeOptionButton(
                          title: '墨纸夜读（深色）',
                          icon: Icons.nightlight_outlined,
                          previewColor: const Color(0xFF181715),
                          textColor: const Color(0xFFE8E1D5),
                          selected: appState.isDarkMode,
                          onTap: () => appState.setDarkMode(true),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _ThemeOptionButton extends StatelessWidget {
  const _ThemeOptionButton({
    required this.title,
    required this.icon,
    required this.previewColor,
    required this.textColor,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color previewColor;
  final Color textColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: previewColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? palette.cinnabar : palette.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: textColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
