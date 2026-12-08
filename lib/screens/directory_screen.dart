import 'package:material_ui/material_ui.dart';

import '../models/bencao_models.dart';
import '../services/app_state.dart';
import '../services/bencao_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/alphabet_index_bar.dart';
import '../widgets/herb_list_tile.dart';
import '../widgets/reading_settings_sheet.dart';
import 'category_detail_screen.dart';
import 'herb_detail_screen.dart';

enum DirectoryMode { alphabet, category }

sealed class _AlphaRow {}

class _AlphaHeaderRow extends _AlphaRow {
  _AlphaHeaderRow(this.letter, this.count);
  final String letter;
  final int count;
}

class _AlphaHerbRow extends _AlphaRow {
  _AlphaHerbRow(this.herb);
  final Herb herb;
}

class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({
    super.key,
    required this.repository,
    required this.appState,
    required this.onTapSearch,
  });

  final BencaoRepository repository;
  final AppState appState;
  final VoidCallback onTapSearch;

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  DirectoryMode _mode = DirectoryMode.alphabet;
  final ScrollController _alphaScrollController = ScrollController();

  static const double _headerHeight = 36.0;
  static const double _tileHeight = 108.0;

  late final List<_AlphaRow> _rows;
  late final Map<String, double> _letterOffsets;
  late final List<MapEntry<double, String>> _offsetToLetter;
  String? _activeLetter;

  @override
  void initState() {
    super.initState();
    _rows = [];
    _letterOffsets = {};
    _offsetToLetter = [];
    double currentOffset = 0;

    for (final letter in widget.repository.availableLetters) {
      final herbs = widget.repository.herbsByLetter[letter] ?? const [];
      _letterOffsets[letter] = currentOffset;
      _offsetToLetter.add(MapEntry(currentOffset, letter));
      _rows.add(_AlphaHeaderRow(letter, herbs.length));
      currentOffset += _headerHeight;
      for (final h in herbs) {
        _rows.add(_AlphaHerbRow(h));
        currentOffset += _tileHeight;
      }
    }

    if (widget.repository.availableLetters.isNotEmpty) {
      _activeLetter = widget.repository.availableLetters.first;
    }
    _alphaScrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _alphaScrollController.removeListener(_onScroll);
    _alphaScrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_alphaScrollController.hasClients || _offsetToLetter.isEmpty) return;
    final pos = _alphaScrollController.offset + 8;
    String current = _offsetToLetter.first.value;
    for (final entry in _offsetToLetter) {
      if (pos >= entry.key) {
        current = entry.value;
      } else {
        break;
      }
    }
    if (current != _activeLetter) {
      setState(() => _activeLetter = current);
    }
  }

  void _jumpToLetter(String letter) {
    final target = _letterOffsets[letter];
    if (target == null || !_alphaScrollController.hasClients) return;
    final maxScroll = _alphaScrollController.position.maxScrollExtent;
    _alphaScrollController.jumpTo(target.clamp(0.0, maxScroll));
    setState(() => _activeLetter = letter);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('本草药性汇解'),
            actions: [
              IconButton(
                tooltip: '阅读设置',
                icon: const Icon(Icons.text_fields_rounded),
                onPressed: () =>
                    showReadingSettingsSheet(context, widget.appState),
              ),
            ],
          ),
          body: Column(
            children: [
              // Quick search entry bar
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: widget.onTapSearch,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: palette.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: palette.inkMuted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '搜索中药名、拼音缩写（如 sm）、性味功效、古籍…',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: palette.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Dual mode switcher
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<DirectoryMode>(
                        showSelectedIcon: false,
                        style: SegmentedButton.styleFrom(
                          backgroundColor: palette.cardBg,
                          selectedBackgroundColor:
                              palette.cinnabar.withValues(alpha: 0.14),
                          selectedForegroundColor: palette.cinnabar,
                          foregroundColor: palette.inkSecondary,
                          side: BorderSide(color: palette.border),
                          visualDensity: VisualDensity.compact,
                        ),
                        segments: const [
                          ButtonSegment(
                            value: DirectoryMode.alphabet,
                            label: Text('按首字母'),
                            icon: Icon(Icons.sort_by_alpha_rounded, size: 17),
                          ),
                          ButtonSegment(
                            value: DirectoryMode.category,
                            label: Text('按功效分类'),
                            icon: Icon(Icons.category_outlined, size: 17),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: (s) {
                          setState(() => _mode = s.first);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _mode == DirectoryMode.alphabet
                    ? _buildAlphabetView(palette)
                    : _buildCategoryView(palette),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAlphabetView(BencaoPalette palette) {
    return Stack(
      children: [
        // Clamp local font scaling slightly inside fixed-height index list so offsets remain exact
        MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.0),
          ),
          child: ListView.builder(
            controller: _alphaScrollController,
            padding: const EdgeInsets.only(right: 26, bottom: 20),
            itemCount: _rows.length,
            itemBuilder: (context, index) {
              final row = _rows[index];
              if (row is _AlphaHeaderRow) {
                return SizedBox(
                  height: _headerHeight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.centerLeft,
                    color: palette.paperBg,
                    child: Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: palette.cinnabar,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            row.letter,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${row.count} 味',
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final herb = (row as _AlphaHerbRow).herb;
              return SizedBox(
                height: _tileHeight,
                child: HerbListTile(
                  herb: herb,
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
                ),
              );
            },
          ),
        ),
        Positioned(
          top: 8,
          bottom: 12,
          right: 2,
          child: AlphabetIndexBar(
            letters: widget.repository.availableLetters,
            activeLetter: _activeLetter,
            onSelectLetter: _jumpToLetter,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryView(BencaoPalette palette) {
    final cats = widget.repository.data.categories;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
      itemCount: cats.length,
      itemBuilder: (context, index) {
        final cat = cats[index];
        final introPreview =
            cat.intro.isNotEmpty ? cat.intro.first : '';
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CategoryDetailScreen(
                      category: cat,
                      repository: widget.repository,
                      appState: widget.appState,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: palette.cinnabar.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: palette.cinnabar.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        '${cat.order}'.padLeft(2, '0'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: palette.cinnabar,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                cat.name,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: palette.inkPrimary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.jade.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${cat.herbIds.length} 味',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: palette.jade,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (introPreview.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              introPreview,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: palette.inkSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: palette.inkMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
