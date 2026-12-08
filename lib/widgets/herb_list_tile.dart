import 'package:material_ui/material_ui.dart';

import '../models/bencao_models.dart';
import '../theme/app_theme.dart';
import 'highlighted_text.dart';

class HerbListTile extends StatelessWidget {
  const HerbListTile({
    super.key,
    required this.herb,
    required this.onTap,
    this.isFavorite = false,
    this.query = '',
    this.subtitleOverride,
    this.badgeOverride,
    this.showCategoryTag = true,
  });

  final Herb herb;
  final VoidCallback onTap;
  final bool isFavorite;
  final String query;
  final String? subtitleOverride;
  final String? badgeOverride;
  final bool showCategoryTag;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: palette.cinnabar.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      herb.firstLetter,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.cinnabar,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: HighlightedText(
                            text: herb.name,
                            query: query,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: palette.inkPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          herb.sourceBook,
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isFavorite)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(
                        Icons.bookmark_rounded,
                        size: 16,
                        color: palette.cinnabar,
                      ),
                    ),
                  if (badgeOverride != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: palette.jade.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badgeOverride!,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: palette.jade,
                        ),
                      ),
                    )
                  else if (showCategoryTag)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: palette.tagBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        herb.categoryName,
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.inkSecondary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (subtitleOverride != null)
                HighlightedText(
                  text: subtitleOverride!,
                  query: query,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: palette.inkSecondary,
                  ),
                )
              else ...[
                if (herb.natureMeridianSummary.isNotEmpty)
                  Text(
                    herb.natureMeridianSummary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: palette.jade,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                if (herb.efficacy.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '功效：${herb.efficacy}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: palette.inkSecondary,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
