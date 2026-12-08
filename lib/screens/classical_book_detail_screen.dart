import 'package:material_ui/material_ui.dart';

import '../models/bencao_models.dart';
import '../services/app_state.dart';
import '../services/bencao_repository.dart';
import '../theme/app_theme.dart';
import 'herb_detail_screen.dart';

class ClassicalBookDetailScreen extends StatefulWidget {
  const ClassicalBookDetailScreen({
    super.key,
    required this.book,
    required this.repository,
    required this.appState,
  });

  final ClassicalBookSummary book;
  final BencaoRepository repository;
  final AppState appState;

  @override
  State<ClassicalBookDetailScreen> createState() =>
      _ClassicalBookDetailScreenState();
}

class _ClassicalBookDetailScreenState extends State<ClassicalBookDetailScreen> {
  String _filterQuery = '';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final allHerbs = widget.repository.getHerbsForBook(widget.book);
    final herbs = _filterQuery.isEmpty
        ? allHerbs
        : allHerbs.where((h) {
            final q = _filterQuery.toLowerCase();
            final quoteText = h.classicalQuotes
                .firstWhere(
                  (c) => c.book == widget.book.name,
                  orElse: () => const ClassicQuote(book: '', paragraphs: []),
                )
                .fullText;
            return h.name.contains(_filterQuery) ||
                h.pinyinFull.contains(q) ||
                h.pinyinInitials.contains(q) ||
                quoteText.contains(_filterQuery);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book.name),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '收录 ${allHerbs.length} 味',
                style: TextStyle(
                  fontSize: 13,
                  color: palette.inkSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: TextField(
              style: TextStyle(fontSize: 14, color: palette.inkPrimary),
              decoration: InputDecoration(
                isDense: true,
                hintText: '筛选药名、拼音或条文内容…',
                hintStyle: TextStyle(fontSize: 13.5, color: palette.inkMuted),
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                filled: true,
                fillColor: palette.cardBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: palette.border),
                ),
              ),
              onChanged: (v) => setState(() => _filterQuery = v.trim()),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: herbs.length,
              itemBuilder: (context, index) {
                final herb = herbs[index];
                final quote = herb.classicalQuotes.firstWhere(
                  (c) => c.book == widget.book.name,
                  orElse: () => const ClassicQuote(book: '', paragraphs: []),
                );
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => HerbDetailScreen(
                            herb: herb,
                            repository: widget.repository,
                            appState: widget.appState,
                            initialTabIndex: 0,
                            initialTargetBook: widget.book.name,
                            initialSearchQuery: _filterQuery,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                herb.name,
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  color: palette.inkPrimary,
                                ),
                              ),
                              const SizedBox(width: 8),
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
                              const Spacer(),
                              Text(
                                '查看详情',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.cinnabar,
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 16,
                                color: palette.cinnabar,
                              ),
                            ],
                          ),
                          if (quote.paragraphs.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              quote.fullText,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.55,
                                color: palette.inkSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
