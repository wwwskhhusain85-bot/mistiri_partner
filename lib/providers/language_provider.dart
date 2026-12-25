import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  static const Map<String, String> languageNames = {
    'en': 'English',
    'bn': 'বাংলা (Bangla)',
    'hi': 'हिन्दी (Hindi)',
    'ur': 'اردو (Urdu)',
    'ml': 'മലയാളം (Malayalam)',
    'as': 'অসমীয়া (Assamese)',
    'ta': 'தமிழ் (Tamil)',
  };

  LanguageProvider() {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('language') ?? 'en';
    _locale = Locale(langCode);
    notifyListeners();
  }

  Future<void> setLanguage(String languageCode) async {
    _locale = Locale(languageCode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', languageCode);
    notifyListeners();
  }

  String get currentLanguageName => languageNames[_locale.languageCode] ?? 'English';
}
