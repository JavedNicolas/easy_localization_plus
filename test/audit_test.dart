import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../bin/audit/audit_command.dart';
import '../bin/audit/key_parser.dart';

void main() {
  const translationKeys = {
    'title',
    'reset_locale',
    'money.zero',
    'money.one',
    'money.other',
    'greeting.male',
    'greeting.female',
    'profile.reset_password.label',
    'profile.name',
  };

  LanguageAudit audit(Map<String, Set<KeyUsage>> used) => auditLanguage(translationKeys, used);

  group('audit, keys used as a text', () {
    test('accepts a key leading to a text', () {
      final result = audit({
        'title': {KeyUsage.text}
      });

      expect(result.hasErrors, isFalse);
    });

    test('reports a missing key', () {
      final result = audit({
        'titel': {KeyUsage.text}
      });

      expect(result.missing, ['titel']);
      expect(result.misused, isEmpty);
    });

    test('reports a key holding plural forms', () {
      final result = audit({
        'money': {KeyUsage.text}
      });

      expect(result.missing, isEmpty);
      expect(result.misused.single.toString(), 'money: holds plural forms, use plural()');
    });

    test('reports a key holding gender forms', () {
      final result = audit({
        'greeting': {KeyUsage.text}
      });

      expect(result.misused.single.toString(), 'greeting: holds gender forms, use tr() with a gender');
    });

    test('reports a key leading to nested keys', () {
      final result = audit({
        'profile': {KeyUsage.text}
      });

      expect(result.misused.single.toString(), 'profile: leads to nested keys, use one of them, such as profile.reset_password.label');
    });
  });

  group('audit, keys used with plural()', () {
    test('accepts a key holding plural forms', () {
      expect(
          audit({
            'money': {KeyUsage.plural}
          }).hasErrors,
          isFalse);
    });

    test('reports a text used with plural()', () {
      final result = audit({
        'title': {KeyUsage.plural}
      });

      expect(result.missing, isEmpty);
      expect(result.misused.single.toString(), 'title: is a text, used with plural(), use tr()');
    });

    test('reports missing plural forms', () {
      expect(
          audit({
            'apples': {KeyUsage.plural}
          }).missing,
          ['apples.other']);
    });
  });

  group('audit, keys used with a gender', () {
    test('accepts a key holding gender forms', () {
      expect(
          audit({
            'greeting': {KeyUsage.gender}
          }).hasErrors,
          isFalse);
    });

    test('reports a text used with a gender', () {
      final result = audit({
        'title': {KeyUsage.gender}
      });

      expect(result.misused.single.toString(), 'title: is a text, used with a gender, remove the gender');
    });

    test('reports missing gender forms', () {
      expect(
          audit({
            'hello': {KeyUsage.gender}
          }).missing,
          ['hello.male', 'hello.female']);
    });
  });

  group('audit, keys used through the keys class', () {
    test('accepts texts, keys with underscores and keys holding nested keys', () {
      final result = audit({
        'title': {KeyUsage.generatedKey},
        'reset_locale': {KeyUsage.generatedKey},
        'profile_reset_password_label': {KeyUsage.generatedKey},
        'money': {KeyUsage.generatedKey},
      });

      expect(result.hasErrors, isFalse);
    });

    test('reports a member naming a plural form, which the generator does not create', () {
      expect(
          audit({
            'money_other': {KeyUsage.generatedKey}
          }).missing,
          ['LocaleKeys.money_other']);
    });

    test('reports an unknown member of the keys class', () {
      expect(
          audit({
            'unknown_key': {KeyUsage.generatedKey}
          }).missing,
          ['LocaleKeys.unknown_key']);
    });
  });

  group('audit, keys whose value is not a text', () {
    const nonTextKeys = {
      'max_items': 'number',
      'colors': 'list',
      'apples.other': 'number',
      'greeting2.male': 'boolean',
    };
    const keys = {'apples.one', 'greeting2.female'};

    LanguageAudit auditNonText(Map<String, Set<KeyUsage>> used) =>
        auditLanguage(keys, used, nonTextKeys: nonTextKeys);

    test('reports a number or a list used as a text', () {
      final result = auditNonText({
        'max_items': {KeyUsage.text},
        'colors': {KeyUsage.text},
      });

      expect(result.missing, isEmpty);
      expect(result.misused.map((key) => '$key'),
          ['max_items: is a number, not a text', 'colors: is a list, not a text']);
    });

    test('reports a plural form that is not a text', () {
      expect(
          auditNonText({
            'apples': {KeyUsage.plural}
          }).misused.single.toString(),
          'apples.other: is a number, not a text');
    });

    test('reports a gender form that is not a text', () {
      expect(
          auditNonText({
            'greeting2': {KeyUsage.gender}
          }).misused.single.toString(),
          'greeting2.male: is a boolean, not a text');
    });

    test('reports a plural form that is not a text when other is a text', () {
      final result = auditLanguage(
        {'pears.other'},
        {
          'pears': {KeyUsage.plural}
        },
        nonTextKeys: {'pears.one': 'number'},
      );

      expect(result.misused.single.toString(), 'pears.one: is a number, not a text');
    });

    test('reports a member of the keys class that only leads to values that are not texts', () {
      final result = auditLanguage(
        const {},
        {
          'config': {KeyUsage.generatedKey}
        },
        nonTextKeys: {'config.limit': 'number'},
      );

      expect(result.missing, isEmpty);
      expect(result.misused.single.toString(), 'LocaleKeys.config: only leads to values that are not texts');
    });

    test('suggests a nested key that leads to a text', () {
      final result = auditLanguage(
        {'menu.title'},
        {
          'menu': {KeyUsage.text}
        },
        nonTextKeys: {'menu.count': 'number'},
      );

      expect(result.misused.single.toString(), 'menu: leads to nested keys, use one of them, such as menu.title');
    });

    test('suggests a deeper nested key that leads to a text', () {
      final result = auditLanguage(
        {'menu.group.label'},
        {
          'menu': {KeyUsage.text}
        },
        nonTextKeys: {'menu.count': 'number'},
      );

      expect(result.misused.single.toString(), 'menu: leads to nested keys, use one of them, such as menu.group.label');
    });

    test('reports a member of the keys class whose value is not a text', () {
      final result = auditNonText({
        'max_items': {KeyUsage.generatedKey}
      });

      expect(result.missing, isEmpty);
      expect(result.misused.single.toString(), 'max_items: is a number, not a text');
    });
  });

  test('lists the keys built with variables as unverifiable', () {
    final result = audit({
      'errors.\$code': {KeyUsage.text}
    });

    expect(result.hasErrors, isFalse);
    expect(result.withVariables, ['errors.\$code']);
  });

  group('audit source parsing', () {
    late Directory srcDir;

    setUp(() {
      srcDir = Directory.systemTemp.createTempSync('audit_usage');
      File('${srcDir.path}/page.dart').writeAsStringSync('''
Text('single_quoted'.tr());
Text("double_quoted".tr());
Text('apples'.plural(2));
Text(plural('money', 2));
Text(tr('greeting', gender: 'male'));
''');
    });

    tearDown(() => srcDir.deleteSync(recursive: true));

    test('records how each key is used', () {
      final used = KeyParser().parseKeysInSourceDir(srcDir);

      expect(used['single_quoted'], {KeyUsage.text});
      expect(used['double_quoted'], {KeyUsage.text});
      expect(used['apples'], {KeyUsage.plural});
      expect(used['money'], {KeyUsage.plural});
      expect(used['greeting'], {KeyUsage.gender});
    });
  });

  group('audit of unreadable translation files', () {
    late Directory root;
    late Directory translationsDir;
    late Directory srcDir;

    setUp(() {
      root = Directory.systemTemp.createTempSync('audit_unreadable');
      translationsDir = Directory('${root.path}/translations')..createSync();
      srcDir = Directory('${root.path}/src')..createSync();
      File('${translationsDir.path}/en.json').writeAsStringSync('{"title": "Hello"}');
      File('${translationsDir.path}/fr.json').writeAsStringSync('{"title": ');
      File('${translationsDir.path}/de.json').writeAsStringSync('{"errors": ":/errors.json"}');
      File('${srcDir.path}/page.dart').writeAsStringSync("Text('title'.tr());");
    });

    tearDown(() => root.deleteSync(recursive: true));

    test('sets aside the keys whose value is not a text', () async {
      File('${translationsDir.path}/en.json')
          .writeAsStringSync('{"title": "Hello", "max_items": 3, "list": {"colors": ["red"], "enabled": true}}');
      final nonTextKeys = <String, Map<String, String>>{};
      final keys = await KeyParser().parseKeysInTranslationsDir(translationsDir, nonTextKeys: nonTextKeys);

      expect(keys['en'], {'title'});
      expect(nonTextKeys['en'], {'max_items': 'number', 'list.colors': 'list', 'list.enabled': 'boolean'});
    });

    test('reads the linked files of a locale with a script code in its own folder', () async {
      File('${translationsDir.path}/zh-Hans.json').writeAsStringSync('{"errors": ":/errors.json"}');
      Directory('${translationsDir.path}/zh-Hans').createSync();
      File('${translationsDir.path}/zh-Hans/errors.json').writeAsStringSync('{"not_found": "未找到"}');
      File('${translationsDir.path}/zh-Hant-TW.json').writeAsStringSync('{"errors": ":/errors.json"}');
      Directory('${translationsDir.path}/zh-Hant-TW').createSync();
      File('${translationsDir.path}/zh-Hant-TW/errors.json').writeAsStringSync('{"not_found": "未找到"}');
      final errors = <String, String>{};
      final keys = await KeyParser().parseKeysInTranslationsDir(translationsDir, errors: errors);

      expect(keys['zh-Hans'], {'errors.not_found'});
      expect(keys['zh-Hant-TW'], {'errors.not_found'});
      expect(errors.keys, isNot(contains('zh-Hans')));
      expect(errors.keys, isNot(contains('zh-Hant-TW')));
    });

    test('reads the other files and reports the unreadable ones', () async {
      final errors = <String, String>{};
      final keys = await KeyParser().parseKeysInTranslationsDir(translationsDir, errors: errors);

      expect(keys.keys, ['en']);
      expect(errors.keys, unorderedEquals(['fr', 'de']));
    });

    test('exits with code 1 after auditing every language', () async {
      final result = await Process.run('dart', [
        'run',
        'easy_localization_plus:audit',
        '-t',
        translationsDir.path,
        '-s',
        srcDir.path,
      ]);
      final output = '${result.stdout}${result.stderr}';

      expect(result.exitCode, 1, reason: output);
      // The report goes to stdout, stderr is kept for errors of the command.
      expect(result.stdout, contains('Cannot read the translation file'));
      expect(result.stderr, isNot(contains('Language:')), reason: output);
      expect(output, contains('Language: fr'));
      expect(output, contains('Language: de'));
      expect(output, contains('Language: en'));
      expect(output, contains('all good!'));
    }, timeout: const Timeout(Duration(minutes: 2)));
  });

  test('audit --help lists the options', () async {
    final result = await Process.run('dart', ['run', 'easy_localization_plus:audit', '--help']);

    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    expect(result.stdout, contains('--translations-dir'));
    expect(result.stdout, contains('--class-name'));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
