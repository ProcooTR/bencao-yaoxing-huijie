import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

class AlphabetIndexBar extends StatefulWidget {
  const AlphabetIndexBar({
    super.key,
    required this.letters,
    required this.activeLetter,
    required this.onSelectLetter,
  });

  final List<String> letters;
  final String? activeLetter;
  final ValueChanged<String> onSelectLetter;

  @override
  State<AlphabetIndexBar> createState() => _AlphabetIndexBarState();
}

class _AlphabetIndexBarState extends State<AlphabetIndexBar> {
  String? _draggingLetter;

  void _handleTouch(Offset localPos, double totalHeight) {
    if (widget.letters.isEmpty || totalHeight <= 0) return;
    final ratio = (localPos.dy / totalHeight).clamp(0.0, 0.9999);
    final idx = (ratio * widget.letters.length)
        .floor()
        .clamp(0, widget.letters.length - 1);
    final letter = widget.letters[idx];
    if (_draggingLetter != letter) {
      setState(() => _draggingLetter = letter);
      HapticFeedback.selectionClick();
      widget.onSelectLetter(letter);
    }
  }

  void _endDrag() {
    if (_draggingLetter != null) {
      setState(() => _draggingLetter = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (widget.letters.isEmpty) return const SizedBox.shrink();

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.centerRight,
      children: [
        if (_draggingLetter != null)
          Positioned(
            right: 44,
            child: Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.cinnabar,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                _draggingLetter!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragStart: (d) =>
                  _handleTouch(d.localPosition, constraints.maxHeight),
              onVerticalDragUpdate: (d) =>
                  _handleTouch(d.localPosition, constraints.maxHeight),
              onVerticalDragEnd: (_) => _endDrag(),
              onVerticalDragCancel: _endDrag,
              onTapDown: (d) =>
                  _handleTouch(d.localPosition, constraints.maxHeight),
              onTapUp: (_) => _endDrag(),
              onTapCancel: _endDrag,
              child: Container(
                width: 28,
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: _draggingLetter != null
                      ? palette.subtleCardBg.withValues(alpha: 0.92)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: widget.letters.map((letter) {
                    final isCurrent = (_draggingLetter ?? widget.activeLetter) == letter;
                    return Expanded(
                      child: Center(
                        child: Container(
                          width: 20,
                          height: 20,
                          alignment: Alignment.center,
                          decoration: isCurrent
                              ? BoxDecoration(
                                  color: palette.cinnabar,
                                  shape: BoxShape.circle,
                                )
                              : null,
                          child: Text(
                            letter,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  isCurrent ? FontWeight.w700 : FontWeight.w600,
                              color: isCurrent
                                  ? Colors.white
                                  : palette.inkSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
