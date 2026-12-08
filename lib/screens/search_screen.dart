import 'package:material_ui/material_ui.dart';

import '../models/bencao_models.dart';
import '../services/app_state.dart';
import '../services/bencao_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/herb_list_tile.dart';
import 'herb_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.repository,
    required this.appState,
  });

  final BencaoRepository repository;
  final AppState appState;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  SearchFilter _filter = SearchFilter.empty;
  bool _showFilters = false;

  static const _quickExamples = [
    '升麻',
    '柴胡',
    'sm',
    'ej',
    '清热解毒',
    '活血化瘀',
    '失眠',
    '抗肿瘤',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    _controller.text = value;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: value.length),
    );
    setState(() => _query = value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasCriteria = _query.isNotEmpty || !_filter.isEmpty;
    final hits = hasCriteria
        ? widget.repository.search(_query, filter: _filter)
        : const <SearchHit>[];

    final tier1 = hits
        .where((h) => h.tier == SearchMatchTier.nameOrPinyin)
        .toList();
    final tier2 = hits
        .where((h) => h.tier == SearchMatchTier.attributeOrOverview)
        .toList();
    final tier3 =
        hits.where((h) => h.tier == SearchMatchTier.fullText).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('检索本草'),
        actions: [
          if (!_filter.isEmpty)
            TextButton(
              onPressed: () => setState(() => _filter = SearchFilter.empty),
              child: Text(
                '清除筛选',
                style: TextStyle(color: palette.cinnabar),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Search bar + filter toggle
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    style: TextStyle(fontSize: 15, color: palette.inkPrimary),
                    decoration: InputDecoration(
                      hintText: '药名 / 拼音或首字母 / 性味功效 / 全文…',
                      hintStyle:
                          TextStyle(fontSize: 13.5, color: palette.inkMuted),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => _setQuery(''),
                            )
                          : null,
                      filled: true,
                      fillColor: palette.cardBg,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: palette.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: palette.border),
                      ),
                    ),
                    onChanged: (v) => setState(() => _query = v.trim()),
                  ),
                ),
                const SizedBox(width: 8),
                Badge(
                  isLabelVisible: _filter.activeCount > 0,
                  label: Text('${_filter.activeCount}'),
                  backgroundColor: palette.cinnabar,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _showFilters = !_showFilters),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: _showFilters || !_filter.isEmpty
                            ? palette.cinnabar.withValues(alpha: 0.12)
                            : palette.cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _showFilters || !_filter.isEmpty
                              ? palette.cinnabar
                              : palette.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            size: 20,
                            color: _showFilters || !_filter.isEmpty
                                ? palette.cinnabar
                                : palette.inkSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '筛选',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: _showFilters || !_filter.isEmpty
                                  ? palette.cinnabar
                                  : palette.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Multi-dimensional filter drawer
          if (_showFilters) _buildFilterPanel(palette),

          // Active filter summary chips when collapsed
          if (!_showFilters && !_filter.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (_filter.nature != null)
                      _activeChip(
                        '性：${_filter.nature}',
                        () => setState(
                          () => _filter = _filter.copyWith(nature: () => null),
                        ),
                        palette,
                      ),
                    if (_filter.flavor != null)
                      _activeChip(
                        '味：${_filter.flavor}',
                        () => setState(
                          () => _filter = _filter.copyWith(flavor: () => null),
                        ),
                        palette,
                      ),
                    if (_filter.meridian != null)
                      _activeChip(
                        '归经：${_filter.meridian}',
                        () => setState(
                          () => _filter =
                              _filter.copyWith(meridian: () => null),
                        ),
                        palette,
                      ),
                    if (_filter.categoryId != null)
                      _activeChip(
                        '分类：${widget.repository.getCategoryById(_filter.categoryId!)?.name ?? ''}',
                        () => setState(
                          () => _filter =
                              _filter.copyWith(categoryId: () => null),
                        ),
                        palette,
                      ),
                  ],
                ),
              ),
            ),

          Expanded(
            child: !hasCriteria
                ? _buildInitialHints(palette)
                : hits.isEmpty
                    ? _buildNoResults(palette)
                    : _buildResults(palette, hits, tier1, tier2, tier3),
          ),
        ],
      ),
    );
  }

  Widget _activeChip(String label, VoidCallback onRemove, BencaoPalette p) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InputChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        onDeleted: onRemove,
        deleteIconColor: p.cinnabar,
        backgroundColor: p.cinnabar.withValues(alpha: 0.1),
        side: BorderSide(color: p.cinnabar.withValues(alpha: 0.3)),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _buildFilterPanel(BencaoPalette palette) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      padding: const EdgeInsets.all(12),
      constraints: const BoxConstraints(maxHeight: 280),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _filterSection(
              '药性',
              BencaoRepository.filterNatures,
              _filter.nature,
              (val) => setState(
                () => _filter = _filter.copyWith(
                  nature: () => _filter.nature == val ? null : val,
                ),
              ),
              palette,
            ),
            const SizedBox(height: 8),
            _filterSection(
              '五味',
              BencaoRepository.filterFlavors,
              _filter.flavor,
              (val) => setState(
                () => _filter = _filter.copyWith(
                  flavor: () => _filter.flavor == val ? null : val,
                ),
              ),
              palette,
            ),
            const SizedBox(height: 8),
            _filterSection(
              '归经',
              BencaoRepository.filterMeridians,
              _filter.meridian,
              (val) => setState(
                () => _filter = _filter.copyWith(
                  meridian: () => _filter.meridian == val ? null : val,
                ),
              ),
              palette,
            ),
            const SizedBox(height: 8),
            Text(
              '功效分类',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: palette.inkSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: widget.repository.data.categories.map((cat) {
                final selected = _filter.categoryId == cat.id;
                return ChoiceChip(
                  label: Text(cat.name),
                  selected: selected,
                  visualDensity: VisualDensity.compact,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    color: selected ? palette.cinnabar : palette.inkPrimary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                  onSelected: (_) => setState(
                    () => _filter = _filter.copyWith(
                      categoryId: () => selected ? null : cat.id,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterSection(
    String title,
    List<String> options,
    String? currentValue,
    ValueChanged<String> onTap,
    BencaoPalette palette,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: palette.inkSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options.map((opt) {
            final selected = currentValue == opt;
            return ChoiceChip(
              label: Text(opt),
              selected: selected,
              visualDensity: VisualDensity.compact,
              labelStyle: TextStyle(
                fontSize: 12,
                color: selected ? palette.cinnabar : palette.inkPrimary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
              onSelected: (_) => onTap(opt),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildInitialHints(BencaoPalette palette) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '快捷检索示例',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: palette.inkPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _quickExamples.map((ex) {
            return ActionChip(
              label: Text(ex),
              onPressed: () => _setQuery(ex),
            );
          }).toList(),
        ),
        const SizedBox(height: 22),
        Card(
          color: palette.subtleCardBg,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.tips_and_updates_outlined,
                        size: 18, color: palette.jade),
                    const SizedBox(width: 8),
                    Text(
                      '支持全方位离线查询',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: palette.jade,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '• 药名与拼音：支持完整药名、临床用名、全拼（chaihu）或首字母缩写（ch、sm、ej/aj）\n'
                  '• 性味归经功效：直接搜「清热解毒」「微寒」「归肝经」等\n'
                  '• 典籍与现代药理全文：搜「补中益气汤」「东垣」「抗肿瘤」「降血糖」等直达条文并高亮\n'
                  '• 多维筛选：点击右上角「筛选」，可按药性、五味、归经与17大功效分类组合过滤',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.65,
                    color: palette.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoResults(BencaoPalette palette) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 46, color: palette.inkMuted),
          const SizedBox(height: 10),
          Text(
            '未找到匹配的中药或文献条文',
            style: TextStyle(fontSize: 15, color: palette.inkSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            '可尝试简化关键词或调整筛选条件',
            style: TextStyle(fontSize: 13, color: palette.inkMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(
    BencaoPalette palette,
    List<SearchHit> allHits,
    List<SearchHit> tier1,
    List<SearchHit> tier2,
    List<SearchHit> tier3,
  ) {
    final items = <_ResultRow>[];
    if (_query.isEmpty) {
      items.add(_ResultHeader('筛选结果', allHits.length));
      items.addAll(allHits.map(_ResultItem.new));
    } else {
      if (tier1.isNotEmpty) {
        items.add(_ResultHeader('药名 / 拼音 / 临床用名匹配', tier1.length));
        items.addAll(tier1.map(_ResultItem.new));
      }
      if (tier2.isNotEmpty) {
        items.add(_ResultHeader('性味归经功效与来源匹配', tier2.length));
        items.addAll(tier2.map(_ResultItem.new));
      }
      if (tier3.isNotEmpty) {
        items.add(_ResultHeader('本草汇言 / 现代药理全文匹配', tier3.length));
        items.addAll(tier3.map(_ResultItem.new));
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final row = items[index];
        if (row is _ResultHeader) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: [
                Text(
                  row.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.cinnabar,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '(${row.count})',
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.inkMuted,
                  ),
                ),
              ],
            ),
          );
        }

        final hit = (row as _ResultItem).hit;
        return HerbListTile(
          herb: hit.herb,
          query: _query,
          isFavorite: widget.appState.isFavorite(hit.herb.id),
          badgeOverride: _query.isEmpty ? null : hit.matchedFieldLabel,
          subtitleOverride: _query.isEmpty ? null : hit.snippet,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => HerbDetailScreen(
                  herb: hit.herb,
                  repository: widget.repository,
                  appState: widget.appState,
                  initialTabIndex: hit.targetTabIndex,
                  initialSearchQuery: _query,
                  initialTargetBook: hit.targetBook,
                  filterQuotesByInitialQuery:
                      hit.tier != SearchMatchTier.nameOrPinyin,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

sealed class _ResultRow {}

class _ResultHeader extends _ResultRow {
  _ResultHeader(this.title, this.count);
  final String title;
  final int count;
}

class _ResultItem extends _ResultRow {
  _ResultItem(this.hit);
  final SearchHit hit;
}
