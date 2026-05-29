import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Hive box name for persisting theme preferences.
const String kThemeBoxName = 'theme_preferences';

/// Key used inside the theme box to store the [ThemeMode] index.
const String kThemeModeKey = 'theme_mode';

/// Provider that manages the app's [ThemeMode] and persists the
/// user's choice via Hive so it survives app restarts.
class ThemeProvider extends ChangeNotifier {
  late Box<int> _box;
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  /// Opens the Hive box and loads the persisted theme mode.
  Future<void> init() async {
    _box = await Hive.openBox<int>(kThemeBoxName);
    final stored = _box.get(kThemeModeKey);
    if (stored != null && stored >= 0 && stored < ThemeMode.values.length) {
      _themeMode = ThemeMode.values[stored];
    }
  }

  /// Toggles between light and dark mode. If the current mode is
  /// [ThemeMode.system], it resolves to dark.
  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    _box.put(kThemeModeKey, _themeMode.index);
    notifyListeners();
  }

  /// Sets the theme mode explicitly.
  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    _box.put(kThemeModeKey, mode.index);
    notifyListeners();
  }
}
