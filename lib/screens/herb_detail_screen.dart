import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/bencao_models.dart';
import '../services/app_state.dart';
import '../services/bencao_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/highlighted_text.dart';
import '../widgets/reading_settings_sheet.dart';
import 'category_detail_screen.dart';

class HerbDetailScreen extends StatefulWidget {
  const HerbDetailScreen({
    super.key,
    required this.herb,
    required this.repository,
    required this.appState,
    this.initialTabIndex = 0,
    this.initialSearchQuery = '',
    this.initialTargetBook,
    this.filterQuotesByInitialQuery = true,
  });

  final Herb herb;
  final BencaoRepository repository;
  final AppState appState;
  /// 0 = 本草汇言, 1 = 来源产地, 2 = 现代药理
  final int initialTabIndex;
  final String initialSearchQuery;
  final String? initialTargetBook;
  final bool filterQuotesByInitialQuery;

  @override
  State<HerbDetailScreen> createState() => _HerbDetailScreenState();
}

class _HerbDetailScreenState extends State<HerbDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final TextEditingController _inHerbSearchController;
  late List<bool> _quoteExpanded;
  late List<GlobalKey> _quoteKeys;
  bool _showInHerbSearch = false;
  bool _rawOverviewExpanded = false;
  bool _filterQuotesByQuery = true;
  String _inHerbQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 2),
    );
    _inHerbQuery = widget.initialSearchQuery.trim();
    _filterQuotesByQuery = widget.filterQuotesByInitialQuery;
    _showInHerbSearch = _inHerbQuery.isNotEmpty && _filterQuotesByQuery;
    _inHerbSearchController = TextEditingController(
      text: _filterQuotesByQuery ? _inHerbQuery : '',
    );

    final quotes = widget.herb.classicalQuotes;
    _quoteExpanded = List<bool>.filled(quotes.length, true);
    _quoteKeys = List<GlobalKey>.generate(quotes.length, (_) => GlobalKey());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.appState.recordVisit(widget.herb.id);
      if (widget.initialTargetBook != null) {
        final idx = quotes.indexWhere((q) => q.book == widget.initialTargetBook);
        if (idx != -1) {
          _scrollToQuote(idx);
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant HerbDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.herb.id != widget.herb.id) {
      final quotes = widget.herb.classicalQuotes;
      _quoteExpanded = List<bool>.filled(quotes.length, true);
      _quoteKeys = List<GlobalKey>.generate(quotes.length, (_) => GlobalKey());
      _inHerbQuery = widget.initialSearchQuery.trim();
      _filterQuotesByQuery = widget.filterQuotesByInitialQuery;
      _showInHerbSearch = _inHerbQuery.isNotEmpty && _filterQuotesByQuery;
      _inHerbSearchController.text = _filterQuotesByQuery ? _inHerbQuery : '';
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _inHerbSearchController.dispose();
    super.dispose();
  }

  void _scrollToQuote(int idx) {
    if (idx < 0 || idx >= _quoteKeys.length) return;
    if (!_quoteExpanded[idx]) {
      setState(() => _quoteExpanded[idx] = true);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _quoteKeys[idx].currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          alignment: 0.08,
        );
      }
    });
  }

  void _setAllQuotesExpanded(bool expanded) {
    setState(() {
      for (int i = 0; i < _quoteExpanded.length; i++) {
        _quoteExpanded[i] = expanded;
      }
    });
  }

  bool get _allExpanded =>
      _quoteExpanded.isNotEmpty && _quoteExpanded.every((e) => e);

  void _copyText(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已复制$label'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _buildHerbSummaryText() {
    final h = widget.herb;
    final buf = StringBuffer();
    buf.writeln('${h.name}（${h.sourceBook}）');
    buf.writeln('分类：${h.categoryName}');
    if (h.natureFlavor.isNotEmpty) buf.writeln('性味：${h.natureFlavor}');
    if (h.meridiansRaw.isNotEmpty) buf.writeln('归经：${h.meridiansRaw}');
    if (h.efficacy.isNotEmpty) buf.writeln('功效：${h.efficacy}');
    if (h.originSource.isNotEmpty) buf.writeln('${h.originLabel}：${h.originSource}');
    if (h.medicinalPart.isNotEmpty) buf.writeln('入药部位：${h.medicinalPart}');
    if (h.producingAreas.isNotEmpty) buf.writeln('主产地：${h.producingAreas}');
    if (h.growthHabits.isNotEmpty) buf.writeln('${h.habitLabel}：${h.growthHabits}');
    if (h.clinicalNames.isNotEmpty) buf.writeln('临床用名：${h.clinicalNames}');
    return buf.toString().trim();
  }

  void _navigateToCategory() {
    final category = widget.repository.getCategoryById(widget.herb.categoryId);
    if (category == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryDetailScreen(
          category: category,
          repository: widget.repository,
          appState: widget.appState,
        ),
      ),
    );
  }

  void _showClassicalTocDialog() {
    final quotes = widget.herb.classicalQuotes;
    if (quotes.isEmpty) return;
    final palette = context.palette;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  children: [
                    Text(
                      '本草汇言典籍目录',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '共 ${quotes.length} 部典籍',
                      style: TextStyle(fontSize: 13, color: palette.inkMuted),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: quotes.length,
                  separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
                  itemBuilder: (_, index) {
                    final q = quotes[index];
                    return ListTile(
                      dense: true,
                      leading: Text(
                        '${index + 1}'.padLeft(2, '0'),
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.cinnabar,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      title: Text(
                        q.book,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: palette.inkPrimary,
                        ),
                      ),
                      subtitle: q.paragraphs.isNotEmpty
                          ? Text(
                              q.paragraphs.first,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: palette.inkMuted,
                              ),
                            )
                          : null,
                      trailing: Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: palette.inkMuted,
                      ),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        if (_tabController.index != 0) {
                          _tabController.animateTo(0);
                        }
                        _scrollToQuote(index);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.herb;
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final palette = context.palette;
        final isFav = widget.appState.isFavorite(h.id);
        final scale = widget.appState.textScale;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Text(
              h.name,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            actions: [
              IconButton(
                tooltip: isFav ? '取消收藏' : '收藏本药',
                icon: Icon(
                  isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  color: isFav ? palette.cinnabar : palette.inkPrimary,
                ),
                onPressed: () => widget.appState.toggleFavorite(h.id),
              ),
              IconButton(
                tooltip: '字体与主题设置',
                icon: const Icon(Icons.text_fields_rounded),
                onPressed: () =>
                    showReadingSettingsSheet(context, widget.appState),
              ),
              PopupMenuButton<String>(
                tooltip: '复制或分享',
                onSelected: (value) {
                  final summary = _buildHerbSummaryText();
                  if (value == 'copy') {
                    _copyText(summary, '「${h.name}」摘要');
                  } else if (value == 'share') {
                    Share.share(summary, subject: '${h.name} - 本草药性汇解');
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'copy',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.copy_rounded, size: 20),
                      title: Text('复制药材摘要'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'share',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.share_outlined, size: 20),
                      title: Text('分享药材摘要'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: _buildHeroHeader(palette, scale),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _PinnedTabBarDelegate(
                    backgroundColor: palette.paperBg,
                    borderColor: palette.border,
                    tabBar: TabBar(
                      controller: _tabController,
                      labelColor: palette.cinnabar,
                      unselectedLabelColor: palette.inkSecondary,
                      indicatorColor: palette.cinnabar,
                      indicatorWeight: 2.5,
                      labelStyle: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                      tabs: [
                        Tab(
                          text: h.classicalQuotes.isEmpty
                              ? '本草汇言'
                              : '本草汇言(${h.classicalQuotes.length})',
                        ),
                        const Tab(text: '来源产地'),
                        Tab(
                          text: h.pharmacology.isEmpty
                              ? '现代药理'
                              : '现代药理(${h.pharmacology.length})',
                        ),
                      ],
                    ),
                  ),
                ),
              ];
            },
            body: TabBarView(
              controller: _tabController,
              children: [
                _buildClassicalQuotesTab(palette, scale),
                _buildOriginTab(palette, scale),
                _buildPharmacologyTab(palette, scale),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Strict user-requested top header hierarchy:
  /// 1. Small clickable category chip on top
  /// 2. Large herb name (+ sourceBook)
  /// 3. Small text showing 性味归经 and 功效 below
  Widget _buildHeroHeader(BencaoPalette palette, double scale) {
    final h = widget.herb;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      decoration: BoxDecoration(
        color: palette.paperBg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Top clickable category tag
          InkWell(
            key: const Key('herb_category_tag'),
            borderRadius: BorderRadius.circular(20),
            onTap: _navigateToCategory,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: palette.cinnabar.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: palette.cinnabar.withValues(alpha: 0.28),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.folder_outlined,
                    size: 13,
                    color: palette.cinnabar,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    h.categoryName,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.cinnabar,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: palette.cinnabar,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          // 2. Large Herb Name + Source Book + Pinyin
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  h.name,
                  key: const Key('herb_hero_name'),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: palette.inkPrimary,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                h.sourceBook,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: palette.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            h.pinyin,
            style: TextStyle(
              fontSize: 12.5,
              color: palette.inkMuted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
          // 3. Small text: 性味归经 & 功效
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (h.natureFlavor.isNotEmpty || h.meridiansRaw.isNotEmpty)
                  Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: 13.5 * scale.clamp(0.9, 1.15),
                        height: 1.55,
                        color: palette.inkPrimary,
                      ),
                      children: [
                        TextSpan(
                          text: '性味归经：',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: palette.jade,
                          ),
                        ),
                        TextSpan(
                          text: [
                            if (h.natureFlavor.isNotEmpty) h.natureFlavor,
                            if (h.meridiansRaw.isNotEmpty) h.meridiansRaw,
                          ].join('；'),
                        ),
                      ],
                    ),
                  ),
                if (h.efficacy.isNotEmpty) ...[
                  if (h.natureFlavor.isNotEmpty || h.meridiansRaw.isNotEmpty)
                    const SizedBox(height: 5),
                  Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: 13.5 * scale.clamp(0.9, 1.15),
                        height: 1.55,
                        color: palette.inkPrimary,
                      ),
                      children: [
                        TextSpan(
                          text: '功效：',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: palette.cinnabar,
                          ),
                        ),
                        TextSpan(text: h.efficacy),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClassicalQuotesTab(BencaoPalette palette, double scale) {
    final quotes = widget.herb.classicalQuotes;
    if (quotes.isEmpty) {
      return _buildEmptyState(
        palette,
        icon: Icons.menu_book_outlined,
        message: '原书未收录【本草汇言】',
      );
    }

    final matchedCount = _inHerbQuery.isEmpty
        ? quotes.length
        : quotes
            .where(
              (q) =>
                  q.book.contains(_inHerbQuery) ||
                  q.fullText.contains(_inHerbQuery),
            )
            .length;

    return Column(
      children: [
        // Toolbar: Quick Book TOC, Expand/Collapse All, In-herb Search Toggle
        Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          decoration: BoxDecoration(
            color: palette.paperBg,
            border: Border(bottom: BorderSide(color: palette.border)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _showClassicalTocDialog,
                    icon: const Icon(Icons.format_list_bulleted_rounded, size: 16),
                    label: const Text('古籍目录'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.inkPrimary,
                      side: BorderSide(color: palette.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _setAllQuotesExpanded(!_allExpanded),
                    icon: Icon(
                      _allExpanded
                          ? Icons.unfold_less_rounded
                          : Icons.unfold_more_rounded,
                      size: 16,
                    ),
                    label: Text(_allExpanded ? '全部收起' : '全部展开'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.inkPrimary,
                      side: BorderSide(color: palette.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: '药内搜索',
                    onPressed: () {
                      setState(() {
                        _showInHerbSearch = !_showInHerbSearch;
                        if (_showInHerbSearch) {
                          _filterQuotesByQuery = true;
                          if (_inHerbSearchController.text.isEmpty &&
                              _inHerbQuery.isNotEmpty) {
                            _inHerbSearchController.text = _inHerbQuery;
                          }
                        } else {
                          _inHerbQuery = '';
                          _filterQuotesByQuery = false;
                          _inHerbSearchController.clear();
                        }
                      });
                    },
                    icon: Icon(
                      _showInHerbSearch
                          ? Icons.search_off_rounded
                          : Icons.search_rounded,
                      size: 20,
                      color: _showInHerbSearch
                          ? palette.cinnabar
                          : palette.inkSecondary,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              if (_showInHerbSearch) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _inHerbSearchController,
                  style: TextStyle(fontSize: 14, color: palette.inkPrimary),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: '在当前药材古籍与药理中搜索关键词…',
                    hintStyle: TextStyle(fontSize: 13, color: palette.inkMuted),
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    suffixIcon: _inHerbQuery.isNotEmpty
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$matchedCount条',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.cinnabar,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _inHerbSearchController.clear();
                                  setState(() => _inHerbQuery = '');
                                },
                              ),
                            ],
                          )
                        : null,
                    filled: true,
                    fillColor: palette.cardBg,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: palette.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: palette.border),
                    ),
                  ),
                  onChanged: (v) {
                    setState(() {
                      _inHerbQuery = v.trim();
                      _filterQuotesByQuery = _inHerbQuery.isNotEmpty;
                      if (_inHerbQuery.isNotEmpty) {
                        for (int i = 0; i < quotes.length; i++) {
                          if (quotes[i].fullText.contains(_inHerbQuery)) {
                            _quoteExpanded[i] = true;
                          }
                        }
                      }
                    });
                  },
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
            child: Column(
              children: List.generate(quotes.length, (index) {
                final q = quotes[index];
                final isHighlightedMatch = _inHerbQuery.isNotEmpty &&
                    (q.book.contains(_inHerbQuery) ||
                        q.fullText.contains(_inHerbQuery));
                if (_filterQuotesByQuery &&
                    _inHerbQuery.isNotEmpty &&
                    !isHighlightedMatch) {
                  return const SizedBox.shrink();
                }
                final expanded = _quoteExpanded[index];

                return Padding(
                  key: _quoteKeys[index],
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: widget.initialTargetBook == q.book
                            ? palette.cinnabar
                            : palette.border,
                        width: widget.initialTargetBook == q.book ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.vertical(
                            top: const Radius.circular(12),
                            bottom: Radius.circular(expanded ? 0 : 12),
                          ),
                          onTap: () {
                            setState(() => _quoteExpanded[index] = !expanded);
                          },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
                            child: Row(
                              children: [
                                Container(
                                  width: 3.5,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: palette.cinnabar,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: HighlightedText(
                                    text: q.book,
                                    query: _inHerbQuery,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: palette.cinnabar,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: '复制此条论述',
                                  icon: Icon(
                                    Icons.copy_rounded,
                                    size: 16,
                                    color: palette.inkMuted,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _copyText(
                                    '${widget.herb.name} · ${q.book}\n${q.fullText}',
                                    q.book,
                                  ),
                                ),
                                Icon(
                                  expanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  size: 22,
                                  color: palette.inkMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (expanded) ...[
                          const Divider(),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: q.paragraphs.map((para) {
                                final isComment = para.startsWith('简误') ||
                                    para.startsWith('按：') ||
                                    para.startsWith('谟按') ||
                                    para.startsWith('注云') ||
                                    para.startsWith('按:');

                                if (isComment) {
                                  return Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(top: 6, bottom: 4),
                                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                                    decoration: BoxDecoration(
                                      color: palette.subtleCardBg,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border(
                                        left: BorderSide(
                                          color: palette.jade,
                                          width: 3,
                                        ),
                                      ),
                                    ),
                                    child: HighlightedText(
                                      text: para,
                                      query: _inHerbQuery,
                                      selectable: true,
                                      style: TextStyle(
                                        fontSize: 14.5 * scale,
                                        height: 1.75,
                                        color: palette.inkPrimary,
                                      ),
                                    ),
                                  );
                                }

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: HighlightedText(
                                    text: para,
                                    query: _inHerbQuery,
                                    selectable: true,
                                    style: TextStyle(
                                      fontSize: 15 * scale,
                                      height: 1.78,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  /// Second tab: 来源产地 (植物来源 / 入药部位 / 主产地 / 原植物习性 + 临床用名 + 原书概述全文兜底)
  Widget _buildOriginTab(BencaoPalette palette, double scale) {
    final h = widget.herb;
    final items = <_OriginField>[
      _OriginField(
        icon: Icons.eco_outlined,
        label: h.originLabel,
        value: h.originSource,
      ),
      _OriginField(
        icon: Icons.spa_outlined,
        label: '入药部位',
        value: h.medicinalPart,
      ),
      _OriginField(
        icon: Icons.place_outlined,
        label: '主产地',
        value: h.producingAreas,
      ),
      _OriginField(
        icon: Icons.wb_sunny_outlined,
        label: h.habitLabel,
        value: h.growthHabits,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
      children: [
        ...items.map((item) {
          final hasValue = item.value.trim().isNotEmpty;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(item.icon, size: 17, color: palette.jade),
                        const SizedBox(width: 7),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: palette.jade,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    HighlightedText(
                      text: hasValue ? item.value : '原书未另述',
                      query: _inHerbQuery,
                      selectable: hasValue,
                      style: TextStyle(
                        fontSize: 15 * scale,
                        height: 1.72,
                        color: hasValue ? palette.inkPrimary : palette.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        if (h.clinicalNames.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.local_pharmacy_outlined,
                          size: 17,
                          color: palette.cinnabar,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          '临床用名',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: palette.cinnabar,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    HighlightedText(
                      text: h.clinicalNames,
                      query: _inHerbQuery,
                      selectable: true,
                      style: TextStyle(
                        fontSize: 15 * scale,
                        height: 1.72,
                        color: palette.inkPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        // Lossless raw overview collapsible fallback
        Card(
          color: palette.subtleCardBg,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () =>
                setState(() => _rawOverviewExpanded = !_rawOverviewExpanded),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.article_outlined,
                        size: 17,
                        color: palette.inkSecondary,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '原书概述全文',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: palette.inkSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _rawOverviewExpanded ? '收起' : '展开查看',
                        style: TextStyle(fontSize: 12, color: palette.inkMuted),
                      ),
                      Icon(
                        _rawOverviewExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: palette.inkMuted,
                      ),
                    ],
                  ),
                  if (_rawOverviewExpanded) ...[
                    const SizedBox(height: 10),
                    HighlightedText(
                      text: h.rawOverview,
                      query: _inHerbQuery,
                      selectable: true,
                      style: TextStyle(
                        fontSize: 14.5 * scale,
                        height: 1.75,
                        color: palette.inkPrimary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPharmacologyTab(BencaoPalette palette, double scale) {
    final items = widget.herb.pharmacology;
    if (items.isEmpty) {
      return _buildEmptyState(
        palette,
        icon: Icons.science_outlined,
        message: '原书未收录【现代药理研究】',
      );
    }

    final hasPharmaMatch = _inHerbQuery.isNotEmpty &&
        items.any((p) => p.contains(_inHerbQuery));
    final visibleEntries = (_filterQuotesByQuery && hasPharmaMatch)
        ? items
            .asMap()
            .entries
            .where((e) => e.value.contains(_inHerbQuery))
            .toList()
        : items.asMap().entries.toList();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
      itemCount: visibleEntries.length,
      itemBuilder: (context, idx) {
        final index = visibleEntries[idx].key;
        final text = visibleEntries[idx].value;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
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
                          '研究 ${(index + 1).toString().padLeft(2, '0')}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: palette.jade,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: '复制此条',
                        icon: Icon(
                          Icons.copy_rounded,
                          size: 16,
                          color: palette.inkMuted,
                        ),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _copyText(
                          '${widget.herb.name} · 现代药理\n$text',
                          '药理条目',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  HighlightedText(
                    text: text,
                    query: _inHerbQuery,
                    selectable: true,
                    style: TextStyle(
                      fontSize: 15 * scale,
                      height: 1.75,
                      color: palette.inkPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(
    BencaoPalette palette, {
    required IconData icon,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: palette.inkMuted),
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(
                fontSize: 15,
                color: palette.inkSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OriginField {
  const _OriginField({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

class _PinnedTabBarDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedTabBarDelegate({
    required this.tabBar,
    required this.backgroundColor,
    required this.borderColor,
  });

  final TabBar tabBar;
  final Color backgroundColor;
  final Color borderColor;

  @override
  double get minExtent => tabBar.preferredSize.height + 1;

  @override
  double get maxExtent => tabBar.preferredSize.height + 1;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedTabBarDelegate oldDelegate) {
    return backgroundColor != oldDelegate.backgroundColor ||
        borderColor != oldDelegate.borderColor ||
        tabBar != oldDelegate.tabBar;
  }
}
