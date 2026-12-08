class BencaoMeta {
  const BencaoMeta({
    required this.title,
    required this.totalHerbs,
    required this.totalCategories,
    required this.totalCoreClassicalBooks,
  });

  final String title;
  final int totalHerbs;
  final int totalCategories;
  final int totalCoreClassicalBooks;

  factory BencaoMeta.fromJson(Map<String, dynamic> json) {
    return BencaoMeta(
      title: json['title'] as String? ?? '历代本草药性汇解',
      totalHerbs: json['totalHerbs'] as int? ?? 0,
      totalCategories: json['totalCategories'] as int? ?? 0,
      totalCoreClassicalBooks: json['totalCoreClassicalBooks'] as int? ?? 0,
    );
  }
}

class FrontMatterSection {
  const FrontMatterSection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.paragraphs,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<String> paragraphs;

  factory FrontMatterSection.fromJson(Map<String, dynamic> json) {
    return FrontMatterSection(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      paragraphs: (json['paragraphs'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class HerbCategory {
  const HerbCategory({
    required this.id,
    required this.order,
    required this.name,
    required this.intro,
    required this.herbIds,
  });

  final String id;
  final int order;
  final String name;
  final List<String> intro;
  final List<String> herbIds;

  factory HerbCategory.fromJson(Map<String, dynamic> json) {
    return HerbCategory(
      id: json['id'] as String? ?? '',
      order: json['order'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      intro: (json['intro'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      herbIds: (json['herbIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class ClassicalBookSummary {
  const ClassicalBookSummary({
    required this.name,
    required this.herbCount,
    required this.herbIds,
  });

  final String name;
  final int herbCount;
  final List<String> herbIds;

  factory ClassicalBookSummary.fromJson(Map<String, dynamic> json) {
    return ClassicalBookSummary(
      name: json['name'] as String? ?? '',
      herbCount: json['herbCount'] as int? ?? 0,
      herbIds: (json['herbIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class ClassicQuote {
  const ClassicQuote({
    required this.book,
    required this.paragraphs,
  });

  final String book;
  final List<String> paragraphs;

  String get fullText => paragraphs.join('\n');

  factory ClassicQuote.fromJson(Map<String, dynamic> json) {
    return ClassicQuote(
      book: json['book'] as String? ?? '',
      paragraphs: (json['paragraphs'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class Herb {
  const Herb({
    required this.id,
    required this.order,
    required this.name,
    required this.sourceBook,
    required this.categoryId,
    required this.categoryName,
    required this.pinyin,
    required this.pinyinFull,
    required this.pinyinInitials,
    required this.firstLetter,
    required this.pinyinAliases,
    required this.originType,
    required this.originSource,
    required this.medicinalPart,
    required this.producingAreas,
    required this.growthHabits,
    required this.natureFlavor,
    required this.natures,
    required this.flavors,
    required this.meridiansRaw,
    required this.meridians,
    required this.efficacy,
    required this.clinicalNames,
    required this.rawOverview,
    required this.classicalQuotes,
    required this.pharmacology,
  });

  final String id;
  final int order;
  final String name;
  final String sourceBook;
  final String categoryId;
  final String categoryName;
  final String pinyin;
  final String pinyinFull;
  final String pinyinInitials;
  final String firstLetter;
  final List<String> pinyinAliases;
  final String originType;
  final String originSource;
  final String medicinalPart;
  final String producingAreas;
  final String growthHabits;
  final String natureFlavor;
  final List<String> natures;
  final List<String> flavors;
  final String meridiansRaw;
  final List<String> meridians;
  final String efficacy;
  final String clinicalNames;
  final String rawOverview;
  final List<ClassicQuote> classicalQuotes;
  final List<String> pharmacology;

  String get natureMeridianSummary {
    final parts = <String>[];
    if (natureFlavor.isNotEmpty) parts.add(natureFlavor);
    if (meridiansRaw.isNotEmpty) parts.add(meridiansRaw);
    return parts.join(' · ');
  }

  String get originLabel {
    switch (originType) {
      case '动物':
        return '动物来源';
      case '矿物':
        return '矿物来源';
      case '真菌':
        return '真菌来源';
      default:
        return '植物来源';
    }
  }

  String get habitLabel {
    switch (originType) {
      case '动物':
        return '原动物习性';
      case '矿物':
        return '原矿物成因';
      case '真菌':
        return '原菌生长习性';
      default:
        return '原植物习性';
    }
  }

  factory Herb.fromJson(Map<String, dynamic> json) {
    return Herb(
      id: json['id'] as String? ?? '',
      order: json['order'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      sourceBook: json['sourceBook'] as String? ?? '',
      categoryId: json['categoryId'] as String? ?? '',
      categoryName: json['categoryName'] as String? ?? '',
      pinyin: json['pinyin'] as String? ?? '',
      pinyinFull: json['pinyinFull'] as String? ?? '',
      pinyinInitials: json['pinyinInitials'] as String? ?? '',
      firstLetter: json['firstLetter'] as String? ?? '#',
      pinyinAliases: (json['pinyinAliases'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      originType: json['originType'] as String? ?? '植物',
      originSource: json['originSource'] as String? ?? '',
      medicinalPart: json['medicinalPart'] as String? ?? '',
      producingAreas: json['producingAreas'] as String? ?? '',
      growthHabits: json['growthHabits'] as String? ?? '',
      natureFlavor: json['natureFlavor'] as String? ?? '',
      natures: (json['natures'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      flavors: (json['flavors'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      meridiansRaw: json['meridiansRaw'] as String? ?? '',
      meridians: (json['meridians'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      efficacy: json['efficacy'] as String? ?? '',
      clinicalNames: json['clinicalNames'] as String? ?? '',
      rawOverview: json['rawOverview'] as String? ?? '',
      classicalQuotes: (json['classicalQuotes'] as List<dynamic>? ?? const [])
          .map((e) => ClassicQuote.fromJson(e as Map<String, dynamic>))
          .toList(),
      pharmacology: (json['pharmacology'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class BencaoData {
  const BencaoData({
    required this.meta,
    required this.frontMatter,
    required this.categories,
    required this.classicalBooks,
    required this.herbs,
  });

  final BencaoMeta meta;
  final List<FrontMatterSection> frontMatter;
  final List<HerbCategory> categories;
  final List<ClassicalBookSummary> classicalBooks;
  final List<Herb> herbs;

  factory BencaoData.fromJson(Map<String, dynamic> json) {
    return BencaoData(
      meta: BencaoMeta.fromJson(json['meta'] as Map<String, dynamic>? ?? {}),
      frontMatter: (json['frontMatter'] as List<dynamic>? ?? const [])
          .map((e) => FrontMatterSection.fromJson(e as Map<String, dynamic>))
          .toList(),
      categories: (json['categories'] as List<dynamic>? ?? const [])
          .map((e) => HerbCategory.fromJson(e as Map<String, dynamic>))
          .toList(),
      classicalBooks: (json['classicalBooks'] as List<dynamic>? ?? const [])
          .map((e) => ClassicalBookSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      herbs: (json['herbs'] as List<dynamic>? ?? const [])
          .map((e) => Herb.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

enum SearchMatchTier {
  nameOrPinyin,
  attributeOrOverview,
  fullText,
}

class SearchHit {
  const SearchHit({
    required this.herb,
    required this.tier,
    required this.matchedFieldLabel,
    required this.snippet,
    this.targetTabIndex = 0,
    this.targetBook,
  });

  final Herb herb;
  final SearchMatchTier tier;
  final String matchedFieldLabel;
  final String snippet;
  /// 0 = 本草汇言, 1 = 来源产地, 2 = 现代药理
  final int targetTabIndex;
  final String? targetBook;
}

class SearchFilter {
  const SearchFilter({
    this.categoryId,
    this.nature,
    this.flavor,
    this.meridian,
  });

  final String? categoryId;
  final String? nature;
  final String? flavor;
  final String? meridian;

  bool get isEmpty =>
      categoryId == null &&
      nature == null &&
      flavor == null &&
      meridian == null;

  int get activeCount {
    int count = 0;
    if (categoryId != null) count++;
    if (nature != null) count++;
    if (flavor != null) count++;
    if (meridian != null) count++;
    return count;
  }

  SearchFilter copyWith({
    String? Function()? categoryId,
    String? Function()? nature,
    String? Function()? flavor,
    String? Function()? meridian,
  }) {
    return SearchFilter(
      categoryId: categoryId != null ? categoryId() : this.categoryId,
      nature: nature != null ? nature() : this.nature,
      flavor: flavor != null ? flavor() : this.flavor,
      meridian: meridian != null ? meridian() : this.meridian,
    );
  }

  static const empty = SearchFilter();
}
