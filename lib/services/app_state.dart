import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';

class AppState extends ChangeNotifier {
  AppState(this._prefs);

  final SharedPreferences _prefs;

  static const _kFavoritesKey = 'bencao_favorites';
  static const _kHistoryKey = 'bencao_history';
  static const _kFontSizeKey = 'bencao_font_size';
  static const _kDarkModeKey = 'bencao_dark_mode';

  late final List<String> _favoriteIds =
      _prefs.getStringList(_kFavoritesKey)?.toList() ?? <String>[];
  late List<String> _historyIds =
      _prefs.getStringList(_kHistoryKey)?.toList() ?? <String>[];
  late ReadingFontSize _fontSize =
      ReadingFontSize.fromName(_prefs.getString(_kFontSizeKey));
  late bool _isDarkMode = _prefs.getBool(_kDarkModeKey) ?? false;

  List<String> get favoriteIds => List.unmodifiable(_favoriteIds);
  List<String> get historyIds => List.unmodifiable(_historyIds);
  ReadingFontSize get fontSize => _fontSize;
  double get textScale => _fontSize.scale;
  bool get isDarkMode => _isDarkMode;
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  bool isFavorite(String herbId) => _favoriteIds.contains(herbId);

  Future<void> toggleFavorite(String herbId) async {
    if (_favoriteIds.contains(herbId)) {
      _favoriteIds.remove(herbId);
    } else {
      _favoriteIds.insert(0, herbId);
    }
    notifyListeners();
    await _prefs.setStringList(_kFavoritesKey, _favoriteIds);
  }

  Future<void> recordVisit(String herbId) async {
    _historyIds.remove(herbId);
    _historyIds.insert(0, herbId);
    if (_historyIds.length > 50) {
      _historyIds = _historyIds.sublist(0, 50);
    }
    notifyListeners();
    await _prefs.setStringList(_kHistoryKey, _historyIds);
  }

  Future<void> clearHistory() async {
    _historyIds.clear();
    notifyListeners();
    await _prefs.setStringList(_kHistoryKey, _historyIds);
  }

  Future<void> setFontSize(ReadingFontSize size) async {
    if (_fontSize == size) return;
    _fontSize = size;
    notifyListeners();
    await _prefs.setString(_kFontSizeKey, size.name);
  }

  Future<void> setDarkMode(bool dark) async {
    if (_isDarkMode == dark) return;
    _isDarkMode = dark;
    notifyListeners();
    await _prefs.setBool(_kDarkModeKey, dark);
  }
}
