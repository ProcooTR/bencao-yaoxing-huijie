import 'dart:convert';
import 'package:flutter/services.dart';

import '../models/bencao_models.dart';

class BencaoRepository {
  BencaoRepository(this.data) {
    _herbById = {for (final h in data.herbs) h.id: h};
    _categoryById = {for (final c in data.categories) c.id: c};
    _buildAlphabetIndex();
  }

  final BencaoData data;
  late final Map<String, Herb> _herbById;
  late final Map<String, HerbCategory> _categoryById;
  late final Map<String, List<Herb>> _herbsByLetter;
  late final List<String> _availableLetters;

  static Future<BencaoRepository> loadFromAsset([
    String assetPath = 'assets/data/bencao_data.json',
  ]) async {
    final jsonString = await rootBundle.loadString(assetPath);
    return loadFromJsonString(jsonString);
  }

  static BencaoRepository loadFromJsonString(String jsonString) {
    final map = json.decode(jsonString) as Map<String, dynamic>;
    return BencaoRepository(BencaoData.fromJson(map));
  }

  Herb? getHerbById(String id) => _herbById[id];
  HerbCategory? getCategoryById(String id) => _categoryById[id];

  List<Herb> getHerbsForCategory(HerbCategory category) {
    return category.herbIds
        .map((id) => _herbById[id])
        .whereType<Herb>()
        .toList();
  }

  List<Herb> getHerbsForBook(ClassicalBookSummary book) {
    return book.herbIds
        .map((id) => _herbById[id])
        .whereType<Herb>()
        .toList();
  }

  Map<String, List<Herb>> get herbsByLetter => _herbsByLetter;
  List<String> get availableLetters => _availableLetters;

  void _buildAlphabetIndex() {
    final grouped = <String, List<Herb>>{};
    for (final herb in data.herbs) {
      grouped.putIfAbsent(herb.firstLetter, () => []).add(herb);
    }
    final letters = grouped.keys.toList()..sort();
    for (final letter in letters) {
      grouped[letter]!.sort((a, b) {
        final cmp = a.pinyinFull.compareTo(b.pinyinFull);
        return cmp != 0 ? cmp : a.name.compareTo(b.name);
      });
    }
    _herbsByLetter = grouped;
    _availableLetters = letters;
  }

  static const List<String> filterNatures = [
    '大寒',
    '微寒',
    '寒',
    '凉',
    '平',
    '微温',
    '温',
    '热',
  ];

  static const List<String> filterFlavors = [
    '辛',
    '甘',
    '苦',
    '酸',
    '咸',
    '淡',
    '涩',
  ];

  static const List<String> filterMeridians = [
    '肺',
    '大肠',
    '胃',
    '脾',
    '心',
    '小肠',
    '膀胱',
    '肾',
    '心包',
    '三焦',
    '胆',
    '肝',
  ];

  bool matchesFilter(Herb herb, SearchFilter filter) {
    if (filter.categoryId != null && herb.categoryId != filter.categoryId) {
      return false;
    }
    if (filter.nature != null) {
      if (filter.nature == '寒') {
        if (!herb.natures.any((n) => n == '寒' || n == '微寒' || n == '大寒')) {
          return false;
        }
      } else if (filter.nature == '温') {
        if (!herb.natures.any((n) => n == '温' || n == '微温')) {
          return false;
        }
      } else if (filter.nature == '凉') {
        if (!herb.natures.any((n) => n == '凉' || n == '微凉')) {
          return false;
        }
      } else if (filter.nature == '热') {
        if (!herb.natures.any((n) => n == '热' || n == '大热')) {
          return false;
        }
      } else if (!herb.natures.contains(filter.nature)) {
        return false;
      }
    }
    if (filter.flavor != null && !herb.flavors.contains(filter.flavor)) {
      return false;
    }
    if (filter.meridian != null && !herb.meridians.contains(filter.meridian)) {
      return false;
    }
    return true;
  }

  List<SearchHit> search(
    String rawQuery, {
    SearchFilter filter = SearchFilter.empty,
  }) {
    final query = rawQuery.trim();
    final qLower = query.toLowerCase().replaceAll(' ', '');

    final candidates = data.herbs.where((h) => matchesFilter(h, filter));
    if (qLower.isEmpty) {
      return candidates
          .map(
            (h) => SearchHit(
              herb: h,
              tier: SearchMatchTier.nameOrPinyin,
              matchedFieldLabel: h.categoryName,
              snippet: h.efficacy.isNotEmpty ? h.efficacy : h.natureMeridianSummary,
              targetTabIndex: 0,
            ),
          )
          .toList();
    }

    final tier1 = <SearchHit>[];
    final tier2 = <SearchHit>[];
    final tier3 = <SearchHit>[];

    for (final h in candidates) {
      // Tier 1: Name / Pinyin / Initials / Aliases / Clinical names
      final nameMatch = h.name.contains(query);
      final pinyinMatch = h.pinyinFull.contains(qLower) ||
          h.pinyinInitials.contains(qLower) ||
          h.pinyinAliases.any(
            (a) => a.replaceAll(' ', '').contains(qLower),
          );
      final clinicalMatch =
          h.clinicalNames.isNotEmpty && h.clinicalNames.contains(query);

      if (nameMatch || pinyinMatch || clinicalMatch) {
        String label = '药名匹配';
        String snippet = h.efficacy.isNotEmpty ? '功效：${h.efficacy}' : h.natureMeridianSummary;
        int tabIdx = 0;
        if (!nameMatch && pinyinMatch) {
          label = '拼音 (${h.pinyin})';
        } else if (!nameMatch && clinicalMatch) {
          label = '临床用名';
          snippet = _extractSnippet(h.clinicalNames, query);
          tabIdx = 1;
        }
        tier1.add(
          SearchHit(
            herb: h,
            tier: SearchMatchTier.nameOrPinyin,
            matchedFieldLabel: label,
            snippet: snippet,
            targetTabIndex: tabIdx,
          ),
        );
        continue;
      }

      // Tier 2: Nature / Flavor / Meridians / Efficacy / Overview
      if (h.natureFlavor.contains(query) ||
          h.meridiansRaw.contains(query) ||
          h.efficacy.contains(query)) {
        final combined = [
          if (h.natureFlavor.contains(query)) h.natureFlavor,
          if (h.meridiansRaw.contains(query)) h.meridiansRaw,
          if (h.efficacy.contains(query)) '功效：${h.efficacy}',
        ].join(' · ');
        tier2.add(
          SearchHit(
            herb: h,
            tier: SearchMatchTier.attributeOrOverview,
            matchedFieldLabel: '性味归经功效',
            snippet: _extractSnippet(combined, query),
            targetTabIndex: 0,
          ),
        );
        continue;
      }

      if (h.rawOverview.contains(query)) {
        tier2.add(
          SearchHit(
            herb: h,
            tier: SearchMatchTier.attributeOrOverview,
            matchedFieldLabel: '来源产地',
            snippet: _extractSnippet(h.rawOverview, query),
            targetTabIndex: 1,
          ),
        );
        continue;
      }

      // Tier 3: 【本草汇言】 or 【现代药理】
      bool matchedClassic = false;
      for (final quote in h.classicalQuotes) {
        final joined = quote.fullText;
        if (quote.book.contains(query) || joined.contains(query)) {
          tier3.add(
            SearchHit(
              herb: h,
              tier: SearchMatchTier.fullText,
              matchedFieldLabel: '本草汇言 · ${quote.book}',
              snippet: joined.contains(query)
                  ? _extractSnippet(joined, query)
                  : _extractSnippet(joined, ''),
              targetTabIndex: 0,
              targetBook: quote.book,
            ),
          );
          matchedClassic = true;
          break;
        }
      }
      if (matchedClassic) continue;

      for (final p in h.pharmacology) {
        if (p.contains(query)) {
          tier3.add(
            SearchHit(
              herb: h,
              tier: SearchMatchTier.fullText,
              matchedFieldLabel: '现代药理',
              snippet: _extractSnippet(p, query),
              targetTabIndex: 2,
            ),
          );
          break;
        }
      }
    }

    // Sort Tier 1 so exact/prefix herb name matches rank highest
    tier1.sort((a, b) {
      int score(Herb h) {
        if (h.name == query || h.pinyinFull == qLower || h.pinyinInitials == qLower) return 0;
        if (h.name.startsWith(query) || h.pinyinFull.startsWith(qLower) || h.pinyinInitials.startsWith(qLower)) return 1;
        if (h.name.contains(query)) return 2;
        return 3;
      }
      final diff = score(a.herb).compareTo(score(b.herb));
      return diff != 0 ? diff : a.herb.pinyinFull.compareTo(b.herb.pinyinFull);
    });

    return [...tier1, ...tier2, ...tier3];
  }

  static String _extractSnippet(String text, String query, {int radius = 34}) {
    if (text.isEmpty) return '';
    if (query.isEmpty) {
      return text.length > 76 ? '${text.substring(0, 76)}…' : text;
    }
    final idx = text.indexOf(query);
    if (idx == -1) {
      return text.length > 76 ? '${text.substring(0, 76)}…' : text;
    }
    final start = (idx - radius).clamp(0, text.length);
    final end = (idx + query.length + radius).clamp(0, text.length);
    final prefix = start > 0 ? '…' : '';
    final suffix = end < text.length ? '…' : '';
    return '$prefix${text.substring(start, end)}$suffix';
  }
}
