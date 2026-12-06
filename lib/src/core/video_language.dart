import 'dart:ui' show PlatformDispatcher;

import 'settings.dart';

const videoLanguageCookieName = 'user_lang';

String videoLanguageCookieValue(AppLanguage language) => switch (language) {
      AppLanguage.simplifiedChinese => 'zhs',
      AppLanguage.traditionalChinese => 'zht',
      AppLanguage.english => 'zhs',
      AppLanguage.system => _systemPrefersTraditional() ? 'zht' : 'zhs',
    };

bool _systemPrefersTraditional() {
  final locale = PlatformDispatcher.instance.locale;
  if (locale.languageCode != 'zh') return false;
  return locale.scriptCode == 'Hant' ||
      const {'TW', 'HK', 'MO'}.contains(locale.countryCode);
}
