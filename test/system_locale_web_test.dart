import 'dart:ui' show PlatformDispatcher;

import 'package:easy_localization_plus/src/system_locale_web.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  test('web system locale comes from Flutter, in the intl format', () async {
    final expected = Intl.canonicalizedLocale(
        PlatformDispatcher.instance.locale.toLanguageTag());

    final locale = await findSystemLocale();

    expect(locale, expected);
    expect(locale, isNot(contains('-')));
    expect(Intl.systemLocale, locale);
  });
}
