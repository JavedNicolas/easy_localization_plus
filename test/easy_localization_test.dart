import 'dart:developer';

import 'package:easy_localization_plus/easy_localization_plus.dart';
import 'package:easy_localization_plus/src/easy_localization_controller.dart';
import 'package:easy_localization_plus/src/localization.dart';
import 'package:easy_logger/easy_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'easy_localization_utils_test.dart';
import 'utils/test_asset_loaders.dart';

void main() {
  group('localization', () {
    var r1 = EasyLocalizationController(
        forceLocale: const Locale('en'),
        path: 'path/en.json',
        supportedLocales: const [Locale('en')],
        useOnlyLangCode: true,
        useFallbackTranslations: false,
        saveLocale: false,
        onLoadError: (FlutterError e) {
          log(e.toString());
        },
        assetLoader: const JsonAssetLoader());
    var r2 = EasyLocalizationController(
        forceLocale: const Locale('en', 'us'),
        supportedLocales: const [Locale('en', 'us')],
        path: 'path/en-us.json',
        useOnlyLangCode: false,
        useFallbackTranslations: false,
        onLoadError: (FlutterError e) {
          log(e.toString());
        },
        saveLocale: false,
        assetLoader: const JsonAssetLoader());
    setUpAll(() async {
      EasyLocalization.logger.enableLevels = <LevelMessages>[
        LevelMessages.error,
        LevelMessages.warning,
      ];

      await r1.loadTranslations();
      await r2.loadTranslations();
      Localization.load(const Locale('en'), translations: r1.translations);
    });
    test('is a localization object', () {
      expect(Localization.instance, isInstanceOf<Localization>());
    });
    test('is a singleton', () {
      expect(Localization.instance, Localization.instance);
    });

    test('is a localization object', () {
      expect(Localization.instance, isInstanceOf<Localization>());
    });

    test('load() succeeds', () async {
      expect(Localization.load(const Locale('en'), translations: r1.translations), true);
    });

    test('load() with fallback succeeds', () async {
      expect(
          Localization.load(const Locale('en'), translations: r1.translations, fallbackTranslations: r2.translations),
          true);
    });

    test('merge fallbackLocale with locale without country code succeeds', () async {
      await EasyLocalizationController(
        forceLocale: const Locale('es', 'AR'),
        supportedLocales: const [Locale('en'), Locale('es'), Locale('es', 'AR')],
        path: 'path/en-us.json',
        useOnlyLangCode: false,
        useFallbackTranslations: true,
        fallbackLocale: const Locale('en'),
        onLoadError: (FlutterError e) {
          throw e;
        },
        saveLocale: false,
        assetLoader: const ImmutableJsonAssetLoader(),
      ).loadTranslations();
    });

    test('localeFromString() succeeds', () async {
      expect(const Locale('ar'), 'ar'.toLocale());
      expect(const Locale('ar', 'DZ'), 'ar_DZ'.toLocale());
      expect(const Locale.fromSubtags(languageCode: 'ar', scriptCode: 'Arab'), 'ar_Arab'.toLocale());
      expect(
          const Locale.fromSubtags(languageCode: 'ar', scriptCode: 'Arab', countryCode: 'DZ'), 'ar_Arab_DZ'.toLocale());
    });

    test('load() Failed assertion', () async {
      try {
        Localization.load(const Locale('en'), translations: null);
      } on AssertionError catch (e) {
        // throw  AssertionError('Expected ArgumentError');
        expect(e, isAssertionError);
      }
    });

    test('load() correctly sets locale path', () async {
      expect(Localization.load(const Locale('en'), translations: r1.translations), true);
      expect(Localization.instance.tr('path'), 'path/en.json');
    });

    test('load() respects useOnlyLangCode', () async {
      expect(Localization.load(const Locale('en'), translations: r1.translations), true);
      expect(Localization.instance.tr('path'), 'path/en.json');

      expect(Localization.load(const Locale('en', 'us'), translations: r2.translations), true);
      expect(Localization.instance.tr('path'), 'path/en-us.json');
    });

    test('controller loads saved locale', () async {
      SharedPreferences.setMockInitialValues({
        'locale': 'en',
      });
      await EasyLocalization.ensureInitialized();
      final controller = EasyLocalizationController(
        supportedLocales: const [Locale('en'), Locale('fb')],
        fallbackLocale: const Locale('fb'),
        path: 'path',
        useOnlyLangCode: true,
        useFallbackTranslations: true,
        onLoadError: (FlutterError e) {
          log(e.toString());
        },
        saveLocale: true,
        assetLoader: const JsonAssetLoader(),
      );
      expect(controller.locale, const Locale('en'));

      SharedPreferences.setMockInitialValues({});
    });

    /// E.g. if user saved a locale that was removed in a later version
    test('controller loads fallback if saved locale is not supported', () async {
      SharedPreferences.setMockInitialValues({
        'locale': 'de',
      });
      await EasyLocalization.ensureInitialized();
      final controller = EasyLocalizationController(
        supportedLocales: const [Locale('en'), Locale('fb')],
        fallbackLocale: const Locale('fb'),
        path: 'path',
        useOnlyLangCode: true,
        useFallbackTranslations: true,
        onLoadError: (FlutterError e) {
          log(e.toString());
        },
        saveLocale: true,
        assetLoader: const JsonAssetLoader(),
      );
      expect(controller.locale, const Locale('fb'));

      SharedPreferences.setMockInitialValues({});
    });

    /// https://github.com/aissat/easy_localization/issues/430
    /// `zz` can never be the device locale, so it cannot be picked by chance.
    test('controller ignores saved locale and uses start locale when saveLocale is false', () async {
      SharedPreferences.setMockInitialValues({
        'locale': 'en',
      });
      await EasyLocalization.ensureInitialized();
      final controller = EasyLocalizationController(
        supportedLocales: const [Locale('en'), Locale('zz'), Locale('fb')],
        fallbackLocale: const Locale('fb'),
        startLocale: const Locale('zz'),
        path: 'path',
        useOnlyLangCode: true,
        useFallbackTranslations: true,
        onLoadError: (FlutterError e) {
          log(e.toString());
        },
        saveLocale: false,
        assetLoader: const JsonAssetLoader(),
      );
      expect(controller.locale, const Locale('zz'));

      SharedPreferences.setMockInitialValues({});
      await EasyLocalization.ensureInitialized();
    });

    test('controller prefers saved locale over start locale when saveLocale is true', () async {
      SharedPreferences.setMockInitialValues({
        'locale': 'en',
      });
      await EasyLocalization.ensureInitialized();
      final controller = EasyLocalizationController(
        supportedLocales: const [Locale('en'), Locale('zz'), Locale('fb')],
        fallbackLocale: const Locale('fb'),
        startLocale: const Locale('zz'),
        path: 'path',
        useOnlyLangCode: true,
        useFallbackTranslations: true,
        onLoadError: (FlutterError e) {
          log(e.toString());
        },
        saveLocale: true,
        assetLoader: const JsonAssetLoader(),
      );
      expect(controller.locale, const Locale('en'));

      SharedPreferences.setMockInitialValues({});
      await EasyLocalization.ensureInitialized();
    });

    test('controller ignores saved locale and uses device locale when saveLocale is false without start locale', () async {
      SharedPreferences.setMockInitialValues({
        'locale': 'zz',
      });
      await EasyLocalization.ensureInitialized();
      const supportedLocales = [Locale('en'), Locale('zz'), Locale('fb')];
      final controller = EasyLocalizationController(
        supportedLocales: supportedLocales,
        fallbackLocale: const Locale('fb'),
        path: 'path',
        useOnlyLangCode: true,
        useFallbackTranslations: true,
        onLoadError: (FlutterError e) {
          log(e.toString());
        },
        saveLocale: false,
        assetLoader: const JsonAssetLoader(),
      );
      expect(
        controller.locale,
        EasyLocalizationController.selectLocaleFrom(
          supportedLocales,
          controller.deviceLocale,
          fallbackLocale: const Locale('fb'),
        ),
      );

      SharedPreferences.setMockInitialValues({});
      await EasyLocalization.ensureInitialized();
    });

    group('locale', () {
      test('locale supports device locale', () {
        const en = Locale('en');
        const en2 = Locale('en', '');
        const enUS = Locale('en', 'US');
        const enGB = Locale('en', 'GB');
        expect(en.supports(enUS), isTrue);
        expect(en2.supports(enUS), isTrue);
        expect(enUS.supports(enUS), isTrue);
        expect(enGB.supports(enUS), isFalse);

        const zh = Locale('zh', '');
        const zh2 = Locale('zh', '');
        const zhCN = Locale('zh', 'CN');
        const zhHans = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans');
        const zhHant = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');
        const zhHansCN = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'CN');
        expect(zh.supports(zhHansCN), isTrue);
        expect(zh2.supports(zhHansCN), isTrue);
        expect(zhCN.supports(zhHansCN), isTrue);
        expect(zhHans.supports(zhHansCN), isTrue);
        expect(zhHant.supports(zhHansCN), isFalse);
        expect(zhHansCN.supports(zhHansCN), isTrue);
      });

      test('select locale from device locale', () {
        const en = Locale('en', '');
        const zh = Locale('zh', '');
        const zhHans = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans');
        const zhHant = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');
        const zhHansCN = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'CN');

        expect(
          EasyLocalizationController.selectLocaleFrom([en, zh], zhHansCN),
          zh,
        );
        expect(
          EasyLocalizationController.selectLocaleFrom([zhHant, zhHans], zhHansCN),
          zhHans,
        );
      });

      test('select best lenguage match if no perfect match exists', () {
        // #674
        const userDeviceLocale = Locale('en', 'FR');
        const supportedLocale1 = Locale('en', 'US');
        const supportedLocale2 = Locale('zh', 'CN');

        expect(
          EasyLocalizationController.selectLocaleFrom(
            [supportedLocale1, supportedLocale2],
            userDeviceLocale,
            fallbackLocale: supportedLocale2,
          ),
          supportedLocale1,
        );
      });

      test('select perfect match if exists', () {
        // #674
        const userDeviceLocale = Locale('en', 'GB');
        const supportedLocale1 = Locale('en', 'US');
        const supportedLocale2 = userDeviceLocale;

        expect(
          EasyLocalizationController.selectLocaleFrom(
            [supportedLocale1, supportedLocale2],
            userDeviceLocale,
            fallbackLocale: supportedLocale2,
          ),
          supportedLocale2,
        );
      });
    });

    group('tr', () {
      var r = EasyLocalizationController(
          forceLocale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('fb')],
          fallbackLocale: const Locale('fb'),
          path: 'path',
          useOnlyLangCode: true,
          useFallbackTranslations: true,
          onLoadError: (FlutterError e) {
            log(e.toString());
          },
          saveLocale: false,
          assetLoader: const JsonAssetLoader());

      setUpAll(() async {
        await r.loadTranslations();
        Localization.load(const Locale('en'),
            translations: r.translations, fallbackTranslations: r.fallbackTranslations);
      });
      test('finds and returns resource', () {
        expect(Localization.instance.tr('test'), 'test');
      });

      test('can resolve resource in any nest level', () {
        expect(
          Localization.instance.tr('nested.super.duper.nested'),
          'nested.super.duper.nested',
        );
      });
      test('can resolve resource that has a key with dots', () {
        expect(
          Localization.instance.tr('nested.but.not.nested'),
          'nested but not nested',
        );
      });

      test('won\'t fail for missing key (no periods)', () {
        expect(
          Localization.instance.tr('Processing'),
          'Processing',
        );
      });

      test('won\'t fail for missing key with periods', () {
        expect(
          Localization.instance.tr('Processing.'),
          'Processing.',
        );
      });

      test('can resolve linked locale messages', () {
        expect(Localization.instance.tr('linked'), 'this is linked');
      });

      test('can resolve linked locale messages and apply modifiers', () {
        expect(Localization.instance.tr('linkAndModify'), 'this is linked and MODIFIED');
      });

      test('can resolve multiple linked locale messages and apply modifiers', () {
        expect(Localization.instance.tr('linkMany'), 'many Locale messages');
      });

      test('can resolve linked locale messages with brackets', () {
        expect(Localization.instance.tr('linkedWithBrackets'), 'linked with brackets.');
      });

      test('can resolve nested linked locale messages', () {
        expect(Localization.instance.tr('linkNested'), 'this is nested link');
      });

      test('applies modifiers after resolving nested links', () {
        expect(Localization.instance.tr('linkNestedModified'), 'NESTED LINK');
      });

      test('keeps a link to an empty message', () {
        expect(Localization.instance.tr('linkToEmpty'), 'empty @:test_empty');
      });

      test('keeps a capitalized link to an empty message', () {
        expect(Localization.instance.tr('linkCapitalizeEmpty'), 'empty @.capitalize:test_empty');
      });

      test('stops on a message linking to itself', () {
        expect(Localization.instance.tr('linkSelf'), 'self @:linkSelf');
      });

      test('stops on messages linking to each other', () {
        expect(Localization.instance.tr('linkCycleA'), 'b @:linkCycleA');
      });

      test('resolves links sharing a prefix', () {
        expect(Localization.instance.tr('linkSharedPrefix'), 'is linked twice');
      });

      test('returns the key when it leads to nested keys', () {
        expect(Localization.instance.tr('day'), 'day');
      });

      test('returns the key when a nested key leads to nested keys', () {
        expect(Localization.instance.tr('nested.super'), 'nested.super');
      });

      test('returns the key when a nested key goes through a text', () {
        expect(Localization.instance.tr('test.foo'), 'test.foo');
      });

      test('does not report a key leading to nested keys as existing', () {
        expect(Localization.instance.exists('day'), false);
      });

      bool logged(String message) => printLog.any((line) => line.toString().contains(message));

      test('warns that a key holds plural forms', overridePrint(() {
        printLog = [];
        Localization.instance.tr('day');
        expect(logged("Localization key [day] holds plural forms: use plural('day', count)"), true);
        expect(logged("Fallback localization key [day] holds plural forms: use plural('day', count)"), true);
      }));

      test('warns that a key holds gender forms', overridePrint(() {
        printLog = [];
        Localization.instance.tr('gender');
        expect(logged("Localization key [gender] holds gender forms: use tr('gender', gender: ...)"), true);
      }));

      test('warns that a key leads to nested keys', overridePrint(() {
        printLog = [];
        Localization.instance.tr('nested');
        expect(logged('Localization key [nested] leads to nested keys (super): use one of them, such as nested.super.duper.nested'),
            true);
      }));

      test('warns that plural() is used on a text', overridePrint(() {
        printLog = [];
        Localization.instance.plural('test', 2);
        expect(logged("Localization key [test.other] not found: [test] is a text, use tr('test') instead of plural()"),
            true);
      }));

      test('warns that a gender is used on a text', overridePrint(() {
        printLog = [];
        Localization.instance.tr('test', gender: 'male');
        expect(logged('Localization key [test.male] not found: [test] is a text, remove the gender'), true);
      }));

      test('returns the key and warns when the value is not a text', overridePrint(() {
        printLog = [];
        expect(Localization.instance.tr('test_number'), 'test_number');
        expect(Localization.instance.tr('test_bool'), 'test_bool');
        expect(Localization.instance.tr('test_list'), 'test_list');
        expect(logged('Localization key [test_number] is a number, not a text'), true);
        expect(logged('Localization key [test_bool] is a boolean, not a text'), true);
        expect(logged('Localization key [test_list] is a list, not a text'), true);
      }));

      test('suggests a nested key that leads to a text', overridePrint(() {
        printLog = [];
        Localization.instance.tr('test_menu');
        expect(logged('such as test_menu.title'), true);
        Localization.instance.tr('test_deep_menu');
        expect(logged('such as test_deep_menu.group.label'), true);
        printLog = [];
        Localization.instance.tr('test_dotted_menu');
        expect(logged('Localization key [test_dotted_menu] leads to nested keys (group.label): use one of them'), true);
        expect(logged('such as'), false);
      }));

      test('warns that a key is missing', overridePrint(() {
        printLog = [];
        Localization.instance.tr('missing_key');
        expect(logged('Localization key [missing_key] not found'), true);
      }));

      test('can resolve any number of nested arguments', () {
        expect(Localization.instance.tr('nestedArguments', args: ['a', 'argument', '!']), 'this is a nested argument!');
      });

      test('can resolve nested named arguments', () {
        expect(
            Localization.instance.tr('nestedNamedArguments',
                namedArgs: {'firstArg': 'this', 'secondArg': 'named argument', 'thirdArg': '!'}),
            'this is a nested named argument!');
      });

      test('returns missing resource as provided', () {
        expect(Localization.instance.tr('test_missing'), 'test_missing');
      });

      test('reports missing resource', overridePrint(() {
        printLog = [];
        expect(Localization.instance.tr('test_missing'), 'test_missing');
        final logIterator = printLog.iterator;
        logIterator.moveNext();
        expect(logIterator.current, contains('Localization key [test_missing] not found'));
        logIterator.moveNext();
        expect(logIterator.current, contains('Fallback localization key [test_missing] not found'));
      }));

      test('uses fallback translations', overridePrint(() {
        printLog = [];
        expect(Localization.instance.tr('test_missing_fallback'), 'fallback!');
      }));

      test('reports missing resource with fallback', overridePrint(() {
        printLog = [];
        expect(Localization.instance.tr('test_missing_fallback'), 'fallback!');
        expect(printLog.first, contains('Localization key [test_missing_fallback] not found'));
      }));

      test('uses empty translation, not using fallback', overridePrint(() {
        printLog = [];
        expect(Localization.instance.tr('test_empty_fallback'), '');
      }));

      test('returns resource and replaces argument', () {
        expect(
          Localization.instance.tr('test_replace_one', args: ['one']),
          'test replace one',
        );
      });

      test('returns resource and replaces argument in any nest level', () {
        expect(
          Localization.instance.tr('nested.super.duper.nested_with_arg', args: ['what a nest']),
          'nested.super.duper.nested_with_arg what a nest',
        );
      });

      test('returns resource and replaces argument sequentially', () {
        expect(
          Localization.instance.tr('test_replace_two', args: ['one', 'two']),
          'test replace one two',
        );
      });

      test('should raise exception if provided arguments length is different from the count of {} in the resource', () {
        // @TODO
      });

      test('return resource and replaces named argument', () {
        expect(
          Localization.instance.tr('test_replace_named', namedArgs: {'arg1': 'one', 'arg2': 'two'}),
          'test named replace one two',
        );
      });

      test('returns resource and replaces named argument in any nest level', () {
        expect(
          Localization.instance.tr('nested.super.duper.nested_with_named_arg', namedArgs: {'arg': 'what a nest'}),
          'nested.super.duper.nested_with_named_arg what a nest',
        );
      });

      test('gender returns the correct resource', () {
        expect(
          Localization.instance.tr('gender', gender: 'male'),
          'Hi man ;)',
        );
        expect(
          Localization.instance.tr('gender', gender: 'female'),
          'Hello girl :)',
        );
      });

      test('gender returns the correct resource and replaces args', () {
        expect(
          Localization.instance.tr('gender_and_replace', gender: 'male', args: ['one']),
          'Hi one man ;)',
        );
        expect(
          Localization.instance.tr('gender_and_replace', gender: 'female', args: ['one']),
          'Hello one girl :)',
        );
      });
    });

    group('tr useFallbackTranslationsForEmptyResources', () {
      var r = EasyLocalizationController(
          forceLocale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('fb')],
          fallbackLocale: const Locale('fb'),
          path: 'path',
          useOnlyLangCode: true,
          useFallbackTranslations: true,
          onLoadError: (FlutterError e) {
            log(e.toString());
          },
          saveLocale: false,
          assetLoader: const JsonAssetLoader());

      setUpAll(() async {
        await r.loadTranslations();
        Localization.load(
          const Locale('en'),
          translations: r.translations,
          fallbackTranslations: r.fallbackTranslations,
          useFallbackTranslationsForEmptyResources: true,
        );
      });

      test('uses fallback translations for empty resource', overridePrint(() {
        printLog = [];
        expect(Localization.instance.tr('test_empty_fallback'), 'fallback!');
      }));

      test('reports empty resource with fallback', overridePrint(() {
        printLog = [];
        expect(Localization.instance.tr('test_empty_fallback'), 'fallback!');
        expect(printLog.first, contains('Localization key [test_empty_fallback] not found'));
      }));

      test('reports empty resource', overridePrint(() {
        printLog = [];
        expect(Localization.instance.tr('test_empty'), 'test_empty');
        final logIterator = printLog.iterator;
        logIterator.moveNext();
        expect(logIterator.current, contains('Localization key [test_empty] not found'));
        logIterator.moveNext();
        expect(logIterator.current, contains('Fallback localization key [test_empty] not found'));
      }));
    });

    group('plural', () {
      var r = EasyLocalizationController(
          forceLocale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('fb')],
          fallbackLocale: const Locale('fb'),
          path: 'path',
          useOnlyLangCode: true,
          useFallbackTranslations: true,
          onLoadError: (FlutterError e) {
            log(e.toString());
          },
          saveLocale: false,
          assetLoader: const JsonAssetLoader());

      setUpAll(() async {
        await r.loadTranslations();
        Localization.load(const Locale('fb'),
            translations: r.translations, fallbackTranslations: r.fallbackTranslations);
      });

      test('zero', () {
        expect(Localization.instance.plural('hat', 0), 'no hats');
      });

      test('one', () {
        expect(Localization.instance.plural('hat', 1), 'one hat');
      });
      test('two', () {
        expect(Localization.instance.plural('hat', 2), 'two hats');
      });

      test('few', () {
        // @TODO not sure how this works
      });

      test('many', () {
        // @TODO not sure how this works
      });

      test('other', () {
        expect(Localization.instance.plural('hat', -1), 'other hats');
      });

      test('other as fallback', () {
        expect(Localization.instance.plural('hat_other', 1), 'other hats');
      });

      test('two as fallback and fallback translations priority', overridePrint(() {
        printLog = [];
        expect(
          Localization.instance.plural('test_fallback_plurals', 2),
          'fallback two',
        );
        expect(printLog, isEmpty);
      }));

      test('two as fallback and fallback translations priority', overridePrint(() {
        printLog = [];
        expect(
          Localization.instance.plural('test_empty_fallback_plurals', 2),
          '',
        );
        expect(printLog, isEmpty);
      }));

      test('with number format', () {
        expect(Localization.instance.plural('day', 3, format: NumberFormat.currency()), 'USD3.00 other days');
      });

      test('zero with args', () {
        expect(Localization.instance.plural('money', 0, args: ['John', '0']), 'John has no money');
      });

      test('one with args', () {
        expect(Localization.instance.plural('money', 1, args: ['John', '1']), 'John has 1 dollar');
      });

      test('other with args', () {
        expect(Localization.instance.plural('money', 3, args: ['John', '3']), 'John has 3 dollars');
      });

      test('zero with named args', () {
        expect(
          Localization.instance.plural('money_named_args', 0, namedArgs: {'name': 'John', 'money': '0'}),
          'John has no money',
        );
      });

      test('one with named args', () {
        expect(
          Localization.instance.plural('money_named_args', 1, namedArgs: {'name': 'John', 'money': '1'}),
          'John has 1 dollar',
        );
      });

      test('other with named args', () {
        expect(
          Localization.instance.plural('money_named_args', 3, namedArgs: {'name': 'John', 'money': '3'}),
          'John has 3 dollars',
        );
      });

      test('named args and value name', () {
        expect(
          Localization.instance.plural('money_named_args', 3, namedArgs: {'name': 'John'}, name: 'money'),
          'John has 3 dollars',
        );
      });
    });

    group('plural useFallbackTranslationsForEmptyResources', () {
      var r = EasyLocalizationController(
          forceLocale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('fb')],
          fallbackLocale: const Locale('fb'),
          path: 'path',
          useOnlyLangCode: true,
          useFallbackTranslations: true,
          onLoadError: (FlutterError e) {
            log(e.toString());
          },
          saveLocale: false,
          assetLoader: const JsonAssetLoader());

      setUpAll(() async {
        await r.loadTranslations();
        Localization.load(
          const Locale('fb'),
          translations: r.translations,
          fallbackTranslations: r.fallbackTranslations,
          useFallbackTranslationsForEmptyResources: true,
        );
      });

      test('two as fallback for empty resource and fallback translations priority', overridePrint(() {
        printLog = [];
        expect(
          Localization.instance.plural('test_empty_fallback_plurals', 2),
          'fallback two',
        );
        expect(printLog, isEmpty);
      }));

      test('reports empty plural resource with fallback', overridePrint(() {
        printLog = [];
        expect(
          Localization.instance.plural('test_empty_fallback_plurals', -1),
          'fallback other',
        );
        expect(printLog.first, contains('Localization key [test_empty_fallback_plurals.other] not found'));
      }));

      test('reports empty plural resource', overridePrint(() {
        printLog = [];
        expect(
          Localization.instance.plural('test_empty_plurals', -1),
          'test_empty_plurals.other',
        );
        final logIterator = printLog.iterator;
        logIterator.moveNext();
        expect(logIterator.current, contains('Localization key [test_empty_plurals.other] not found'));
        logIterator.moveNext();
        expect(logIterator.current, contains('Fallback localization key [test_empty_plurals.other] not found'));
      }));
    });

    group('extensions', () {
      // setUpAll(() async {
      //   await Localization.load(Locale('en'),
      //       path: 'path',
      //       useOnlyLangCode: true,
      //       assetLoader: JsonAssetLoader());
      // });
      group('string', () {
        test('tr', () {
          expect('test'.tr(), 'test');
        });

        test('trExists', () {
          expect('test'.trExists(), true);
          expect('xyz'.trExists(), false);
        });

        test('plural', () {
          expect('day'.plural(0), '0 days');
        });
      });
    });

    group('extensions', () {
      // setUpAll(() async {
      //   await Localization.load(Locale('en'),
      //       path: 'path',
      //       useOnlyLangCode: true,
      //       assetLoader: JsonAssetLoader());
      // });
      group('string', () {
        test('tr', () {
          expect(tr('test'), 'test');
        });
        test('trExists', () {
          expect(trExists('test'), true);
          expect(trExists('xyz'), false);
        });
        test('plural', () {
          expect(plural('day', 0), '0 days');
        });
      });
    });
  });
}
