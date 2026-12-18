import 'package:flutter/material.dart';

import '../utils/constants.dart';

/// Preferências globais da app (tema e cidade da meteorologia).
///
/// Está num Provider porque afeta vários ecrãs ao mesmo tempo:
/// o tema muda a app toda e a cidade muda o cartão de meteorologia
/// no ecrã principal.
class SettingsProvider extends ChangeNotifier {
  bool _isDarkMode = false;
  City _city = kCities.first; // Lisboa por defeito

  bool get isDarkMode => _isDarkMode;
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;
  City get city => _city;

  void setDarkMode(bool value) {
    _isDarkMode = value;
    notifyListeners();
  }

  void setCity(City city) {
    _city = city;
    notifyListeners();
  }
}
