import 'package:material_ui/material_ui.dart';

import '../models/bencao_models.dart';
import '../services/app_state.dart';
import '../services/bencao_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/herb_list_tile.dart';
import 'herb_detail_screen.dart';

class CategoryDetailScreen extends StatefulWidget {
  const CategoryDetailScreen({
    super.key,
    required this.category,
    required this.repository,
    required this.appState,
  });

  final HerbCategory category;
  final BencaoRepository repository;
  final AppState appState;

  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  bool _introExpanded = true;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final herbs = widget.repository.getHerbsForCategory(widget.category);

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final scale = widget.appState.textScale;
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.category.name),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    '共 ${herbs.length} 味',
                    style: TextStyle(
                      fontSize: 13,
                      color: palette.inkSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: ListView.builder(
            padding: const EdgeInsets.only(bottom: 28),
            itemCount: herbs.length + (widget.category.intro.isNotEmpty ? 1 : 0),
            itemBuilder: (context, index) {
              if (widget.category.intro.isNotEmpty && index == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                  child: Card(
                    color: palette.subtleCardBg,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () =>
                          setState(() => _introExpanded = !_introExpanded),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.menu_book_outlined,
                                  size: 18,
                                  color: palette.cinnabar,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${widget.category.name}简介',
                                  style: TextStyle(
                                    fontSize: 15 * scale,
                                    fontWeight: FontWeight.w700,
                                    color: palette.cinnabar,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  _introExpanded ? '收起' : '展开',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: palette.inkMuted,
                                  ),
                                ),
                                Icon(
                                  _introExpanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  size: 20,
                                  color: palette.inkMuted,
                                ),
                              ],
                            ),
                            if (_introExpanded) ...[
                              const SizedBox(height: 10),
                              ...widget.category.intro.map(
                                (p) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    p,
                                    style: TextStyle(
                                      fontSize: 14 * scale,
                                      height: 1.7,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }

              final herbIndex =
                  widget.category.intro.isNotEmpty ? index - 1 : index;
              final herb = herbs[herbIndex];
              return HerbListTile(
                herb: herb,
                showCategoryTag: false,
                isFavorite: widget.appState.isFavorite(herb.id),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => HerbDetailScreen(
                        herb: herb,
                        repository: widget.repository,
                        appState: widget.appState,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
