import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Describes a supported UI language in NeuroPulse Lab.
///
/// To add a new language (e.g. German, Spanish, Arabic):
/// 1. Copy `assets/i18n/en.json` to `assets/i18n/<code>.json` and translate values.
/// 2. Add a [SupportedLanguage] entry to [SupportedLanguage.all].
class SupportedLanguage {
  final String code;
  final String nativeName;
  final String englishName;
  final String flagLabel;
  final bool isRtl;

  const SupportedLanguage({
    required this.code,
    required this.nativeName,
    required this.englishName,
    required this.flagLabel,
    this.isRtl = false,
  });

  Locale get locale => Locale(code);

  static const english = SupportedLanguage(
    code: 'en',
    nativeName: 'English',
    englishName: 'English',
    flagLabel: 'EN',
  );

  static const turkish = SupportedLanguage(
    code: 'tr',
    nativeName: 'Türkçe',
    englishName: 'Turkish',
    flagLabel: 'TR',
  );

  static const german = SupportedLanguage(
    code: 'de',
    nativeName: 'Deutsch',
    englishName: 'German',
    flagLabel: 'DE',
  );

  static const spanish = SupportedLanguage(
    code: 'es',
    nativeName: 'Español',
    englishName: 'Spanish',
    flagLabel: 'ES',
  );

  static const french = SupportedLanguage(
    code: 'fr',
    nativeName: 'Français',
    englishName: 'French',
    flagLabel: 'FR',
  );

  static const arabic = SupportedLanguage(
    code: 'ar',
    nativeName: 'العربية',
    englishName: 'Arabic',
    flagLabel: 'AR',
    isRtl: true,
  );

  /// Registry of all 6 bundled languages. English ('en') is always the canonical base.
  static const List<SupportedLanguage> all = [
    english,
    turkish,
    german,
    spanish,
    french,
    arabic,
  ];

  static SupportedLanguage fromCode(String code) {
    return all.firstWhere(
      (lang) => lang.code == code,
      orElse: () => english,
    );
  }
}

/// Extensible JSON-backed localization engine with English ('en') fallback.
class AppLocalizations {
  final Locale locale;
  final Map<String, String> _strings;
  final Map<String, String> _fallbackEn;

  AppLocalizations._(this.locale, this._strings, this._fallbackEn);

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static List<Locale> get supportedLocales =>
      SupportedLanguage.all.map((e) => e.locale).toList();

  static AppLocalizations of(BuildContext context) {
    final instance =
        Localizations.of<AppLocalizations>(context, AppLocalizations);
    assert(instance != null, 'AppLocalizations not found in widget tree');
    return instance!;
  }

  /// Resolves [key] in active language, falling back to English, then [key].
  /// Supports `{placeholder}` parameter replacement via [params].
  String tr(String key, [Map<String, String>? params]) {
    String value = _strings[key] ?? _fallbackEn[key] ?? key;
    if (params != null) {
      params.forEach((k, v) {
        value = value.replaceAll('{$k}', v);
      });
    }
    return value;
  }

  static Future<AppLocalizations> load(Locale locale) async {
    final enRaw = await rootBundle.loadString('assets/i18n/en.json');
    final Map<String, String> enMap = _decodeMap(enRaw);

    if (locale.languageCode == 'en') {
      return AppLocalizations._(locale, enMap, enMap);
    }

    try {
      final raw = await rootBundle
          .loadString('assets/i18n/${locale.languageCode}.json');
      return AppLocalizations._(locale, _decodeMap(raw), enMap);
    } catch (_) {
      return AppLocalizations._(const Locale('en'), enMap, enMap);
    }
  }

  static Map<String, String> _decodeMap(String rawJson) {
    final decoded = json.decode(rawJson) as Map<String, dynamic>;
    return decoded.map((k, v) => MapEntry(k, v.toString()));
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return SupportedLanguage.all
        .any((lang) => lang.code == locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) =>
      AppLocalizations.load(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}
