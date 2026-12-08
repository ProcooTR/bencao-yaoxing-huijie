import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import '../services/bencao_repository.dart';
import '../theme/app_theme.dart';
import 'classical_book_detail_screen.dart';

class ClassicsIndexScreen extends StatefulWidget {
  const ClassicsIndexScreen({
    super.key,
    required this.repository,
    required this.appState,
  });

  final BencaoRepository repository;
  final AppState appState;

  @override
  State<ClassicsIndexScreen> createState() => _ClassicsIndexScreenState();
}

class _ClassicsIndexScreenState extends State<ClassicsIndexScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final allBooks = widget.repository.data.classicalBooks;
    final books = _query.isEmpty
        ? allBooks
        : allBooks.where((b) => b.name.contains(_query)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('历代本草典籍'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '共 ${allBooks.length} 部',
                style: TextStyle(fontSize: 13, color: palette.inkSecondary),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
            child: TextField(
              style: TextStyle(fontSize: 14, color: palette.inkPrimary),
              decoration: InputDecoration(
                isDense: true,
                hintText: '筛选典籍书名（如 神农本草经、本草纲目…）',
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
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 24),
              itemCount: books.length,
              itemBuilder: (context, index) {
                final book = books[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ClassicalBookDetailScreen(
                              book: book,
                              repository: widget.repository,
                              appState: widget.appState,
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: palette.jade.withValues(alpha: 0.11),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.auto_stories_outlined,
                                size: 18,
                                color: palette.jade,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                book.name,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: palette.inkPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: palette.tagBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '收录 ${book.herbCount} 味',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.inkSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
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
            ),
          ),
        ],
      ),
    );
  }
}
