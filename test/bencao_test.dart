import 'dart:io';

import 'package:bencao_app/models/bencao_models.dart';
import 'package:bencao_app/screens/category_detail_screen.dart';
import 'package:bencao_app/screens/herb_detail_screen.dart';
import 'package:bencao_app/screens/home_shell.dart';
import 'package:bencao_app/screens/mine_screen.dart';
import 'package:bencao_app/services/app_state.dart';
import 'package:bencao_app/services/bencao_repository.dart';
import 'package:bencao_app/theme/app_theme.dart';
import 'package:bencao_app/widgets/highlighted_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late BencaoRepository repo;
  late AppState appState;

  setUpAll(() async {
    final jsonStr =
        await File('assets/data/bencao_data.json').readAsString();
    repo = BencaoRepository.loadFromJsonString(jsonStr);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    appState = AppState(prefs);
  });

  group('Offline dataset and search integrity', () {
    test('loads 342 unique herbs, 17 categories, 36 classical books, and front matter', () {
      expect(repo.data.herbs.length, 342);
      expect(repo.data.categories.length, 17);
      expect(repo.data.classicalBooks.length, 36);
      expect(repo.data.frontMatter.length, 2);
      expect(repo.data.frontMatter.first.title, '序');
      expect(repo.data.frontMatter.last.title, '前言');
    });

    test('supports pinyin initials, polyphonic aliases, and tiered search', () {
      // sm -> 升麻
      final smHits = repo.search('sm');
      expect(smHits.any((h) => h.herb.name == '升麻'), isTrue);

      // aj and ej both find 阿胶
      final ajHits = repo.search('aj');
      final ejHits = repo.search('ej');
      expect(ajHits.any((h) => h.herb.name == '阿胶'), isTrue);
      expect(ejHits.any((h) => h.herb.name == '阿胶'), isTrue);

      // Full-text search hits classical quotes or pharmacology
      final fullHits = repo.search('艾滋病病毒');
      expect(
        fullHits.any(
          (h) =>
              h.herb.name == '升麻' &&
              h.tier == SearchMatchTier.fullText &&
              h.targetTabIndex == 2,
        ),
        isTrue,
      );
    });

    test('multi-dimensional filter combines nature, flavor, meridian, and category', () {
      final hits = repo.search(
        '',
        filter: const SearchFilter(
          nature: '微寒',
          flavor: '苦',
          meridian: '肝',
        ),
      );
      expect(hits, isNotEmpty);
      expect(hits.any((h) => h.herb.name == '柴胡'), isTrue);
      for (final hit in hits) {
        expect(hit.herb.natures, contains('微寒'));
        expect(hit.herb.flavors, contains('苦'));
        expect(hit.herb.meridians, contains('肝'));
      }
    });
  });

  group('UI layout and interactions', () {
    testWidgets('HomeShell renders directory with A-Z and category toggle', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildLightTheme(),
          home: HomeShell(repository: repo, appState: appState),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('本草药性汇解'), findsOneWidget);
      expect(find.text('按首字母'), findsOneWidget);
      expect(find.text('按功效分类'), findsOneWidget);

      await tester.tap(find.text('按功效分类'));
      await tester.pumpAndSettle();
      expect(find.text('解表类'), findsOneWidget);
    });

    testWidgets('HerbDetailScreen matches exact top hierarchy, 3 tab order, and category jump', (tester) async {
      final shengma = repo.data.herbs.firstWhere((h) => h.name == '升麻');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildLightTheme(),
          home: HerbDetailScreen(
            herb: shengma,
            repository: repo,
            appState: appState,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Top section: clickable category tag above large herb name and nature/efficacy
      final categoryTagFinder = find.byKey(const Key('herb_category_tag'));
      expect(categoryTagFinder, findsOneWidget);

      final tagY = tester.getTopLeft(categoryTagFinder).dy;
      final nameY =
          tester.getTopLeft(find.byKey(const Key('herb_hero_name'))).dy;
      expect(tagY, lessThan(nameY));

      expect(find.textContaining('性味归经：', findRichText: true), findsOneWidget);
      expect(find.textContaining('功效：', findRichText: true), findsOneWidget);

      // 3 Tabs in strict order: 本草汇言 -> 来源产地 -> 现代药理
      final hcTab = find.textContaining('本草汇言(');
      final originTab = find.text('来源产地');
      final pharmaTab = find.textContaining('现代药理(');
      expect(hcTab, findsOneWidget);
      expect(originTab, findsOneWidget);
      expect(pharmaTab, findsOneWidget);

      final hcX = tester.getCenter(hcTab).dx;
      final originX = tester.getCenter(originTab).dx;
      final pharmaX = tester.getCenter(pharmaTab).dx;
      expect(hcX, lessThan(originX));
      expect(originX, lessThan(pharmaX));

      // Default tab displays classical quotes
      expect(find.text('《神农本草经》'), findsOneWidget);

      // Switch to 来源产地 tab
      await tester.tap(originTab);
      await tester.pumpAndSettle();
      expect(find.text('植物来源'), findsOneWidget);
      expect(find.text('入药部位'), findsOneWidget);
      expect(find.text('主产地'), findsOneWidget);
      expect(find.text('原植物习性'), findsOneWidget);

      // Switch to 现代药理 tab
      await tester.tap(pharmaTab);
      await tester.pumpAndSettle();
      expect(find.text('研究 01'), findsOneWidget);

      // Tap category tag to navigate to CategoryDetailScreen
      await tester.tap(categoryTagFinder);
      await tester.pumpAndSettle();
      expect(find.byType(CategoryDetailScreen), findsOneWidget);
      expect(find.text('解表类简介'), findsOneWidget);
    });

    testWidgets('Classical TOC bottom sheet jumps to target classical book', (tester) async {
      final shengma = repo.data.herbs.firstWhere((h) => h.name == '升麻');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildLightTheme(),
          home: HerbDetailScreen(
            herb: shengma,
            repository: repo,
            appState: appState,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('古籍目录'));
      await tester.pumpAndSettle();
      expect(find.text('本草汇言典籍目录'), findsOneWidget);

      final lastBook = shengma.classicalQuotes.last.book;
      final tocItem = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(lastBook),
      );
      final sheetScrollable = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(tocItem, 200, scrollable: sheetScrollable);
      await tester.ensureVisible(tocItem);
      await tester.pumpAndSettle();
      await tester.tap(tocItem);
      await tester.pumpAndSettle();

      expect(find.text(lastBook), findsOneWidget);
    });

    testWidgets('Missing sections show graceful fallback notices', (tester) async {
      final banlangen = repo.data.herbs.firstWhere((h) => h.name == '板蓝根');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildLightTheme(),
          home: HerbDetailScreen(
            herb: banlangen,
            repository: repo,
            appState: appState,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('原书未收录【本草汇言】'), findsOneWidget);
    });

    test('proofread dataset contains no garbled control chars and restores rare glyphs', () async {
      final raw = await File('assets/data/bencao_data.json').readAsString();
      expect(raw.contains('\u0081'), isFalse);
      expect(raw.contains('‚'), isFalse);
      expect(raw.contains('ƒ'), isFalse);
      expect(raw.contains('\ue300'), isFalse);
      expect(raw.contains('\ufffd'), isFalse);

      final shudihuang = repo.data.herbs.firstWhere((h) => h.name == '熟地黄');
      expect(shudihuang.classicalQuotes.length, greaterThanOrEqualTo(19));
      expect(shudihuang.pharmacology.length, 6);

      final fuzi = repo.data.herbs.firstWhere((h) => h.name == '附子');
      expect(fuzi.classicalQuotes.any((q) => q.fullText.contains('筋惕肉瞤')), isTrue);

      final baizhi = repo.data.herbs.firstWhere((h) => h.name == '白芷');
      expect(baizhi.classicalQuotes.any((q) => q.fullText.contains('面皯')), isTrue);

      final chantui = repo.data.herbs.firstWhere((h) => h.name == '蝉蜕');
      expect(chantui.classicalQuotes.any((q) => q.fullText.contains('寇宗奭')), isTrue);

      final tiannanxing = repo.data.herbs.firstWhere((h) => h.name == '天南星');
      expect(tiannanxing.classicalQuotes.any((q) => q.fullText.contains('口眼喎斜')), isTrue);
    });

    testWidgets('Tier 1 name match shows all quotes with highlight while Tier 3 filters quotes', (tester) async {
      final shengma = repo.data.herbs.firstWhere((h) => h.name == '升麻');

      // Tier 1: filterQuotesByInitialQuery = false -> all quotes visible + highlighted
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildLightTheme(),
          home: HerbDetailScreen(
            herb: shengma,
            repository: repo,
            appState: appState,
            initialSearchQuery: '升麻',
            filterQuotesByInitialQuery: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 《神农本草经》 usually does not mention "升麻" inside body text, yet must remain visible
      expect(find.text('《神农本草经》'), findsOneWidget);
      final highlightedWidgets = tester.widgetList<HighlightedText>(
        find.byType(HighlightedText),
      );
      expect(highlightedWidgets.any((w) => w.query == '升麻'), isTrue);

      // Tier 3: Chaihu matched via fullText -> quotes without "升麻" are hidden
      final chaihu = repo.data.herbs.firstWhere((h) => h.name == '柴胡');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildLightTheme(),
          home: HerbDetailScreen(
            key: ValueKey(chaihu.id),
            herb: chaihu,
            repository: repo,
            appState: appState,
            initialSearchQuery: '升麻',
            filterQuotesByInitialQuery: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final visibleNonMatching = chaihu.classicalQuotes.where(
        (q) => !q.book.contains('升麻') && !q.fullText.contains('升麻'),
      );
      if (visibleNonMatching.isNotEmpty) {
        expect(find.text(visibleNonMatching.first.book), findsNothing);
      }
      final visibleMatching = chaihu.classicalQuotes.firstWhere(
        (q) => q.fullText.contains('升麻'),
      );
      expect(find.text(visibleMatching.book), findsOneWidget);
    });

    testWidgets('MineScreen renders About section with v1.2.0 metadata', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildLightTheme(),
          home: MineScreen(repository: repo, appState: appState),
        ),
      );
      await tester.pumpAndSettle();

      final listFinder = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('关于'),
        300,
        scrollable: listFinder,
      );
      await tester.pumpAndSettle();

      expect(find.text('关于'), findsOneWidget);
      expect(find.text('v1.2.0'), findsOneWidget);
      expect(find.text('朔寅'), findsOneWidget);
      expect(find.text('raymond_thai@qq.com'), findsOneWidget);
      expect(find.text(kGithubRepoUrl), findsOneWidget);
    });
  });
}
