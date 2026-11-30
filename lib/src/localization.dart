import 'package:easy_localization_plus/easy_localization_plus.dart';
import 'package:flutter/widgets.dart';

import 'plural_rules.dart';
import 'translations.dart';

class Localization {
  Translations? _translations, _fallbackTranslations;
  late Locale _locale;

  final RegExp _replaceArgRegex = RegExp('{}');
  final RegExp _linkKeyMatcher =
      RegExp(r'(?:@(?:\.[a-z]+)?:(?:[\w\-_|.]+|\([\w\-_|.]+\)))');
  final RegExp _linkKeyPrefixMatcher = RegExp(r'^@(?:\.([a-z]+))?:');
  final RegExp _bracketsMatcher = RegExp('[()]');
  final _modifiers = <String, String Function(String?)>{
    'upper': (String? val) => val!.toUpperCase(),
    'lower': (String? val) => val!.toLowerCase(),
    'capitalize': (String? val) => '${val![0].toUpperCase()}${val.substring(1)}'
  };

  bool _useFallbackTranslationsForEmptyResources = false;
  bool _ignorePluralRules = false;

  Localization();

  static Localization? _instance;

  static Localization get instance => _instance ?? (_instance = Localization());

  static Localization? of(BuildContext context) =>
      Localizations.of<Localization>(context, Localization);

  static bool load(
    Locale locale, {
    Translations? translations,
    Translations? fallbackTranslations,
    bool useFallbackTranslationsForEmptyResources = false,
    bool ignorePluralRules = true,
  }) {
    instance._locale = locale;
    instance._translations = translations;
    instance._fallbackTranslations = fallbackTranslations;
    instance._useFallbackTranslationsForEmptyResources =
        useFallbackTranslationsForEmptyResources;
    instance._ignorePluralRules = ignorePluralRules;
    return translations == null ? false : true;
  }

  String tr(
    String key, {
    List<String>? args,
    Map<String, String>? namedArgs,
    String? gender,
  }) {
    late String res;

    final resolvedKey = gender != null ? '$key.$gender' : key;
    if (gender != null) {
      res = _gender(key, gender: gender);
    } else {
      res = _resolve(key);
    }

    res = _replaceLinks(res, resolving: [resolvedKey]);

    res = _replaceNamedArgs(res, namedArgs);

    return _replaceArgs(res, args);
  }

  /// Replaces each link of [res] with the message it points to, after
  /// replacing the links of that message. [resolving] holds the keys being
  /// resolved: a link to one of them is circular and is left as is.
  String _replaceLinks(
    String res, {
    bool logging = true,
    List<String> resolving = const [],
  }) {
    return res.replaceAllMapped(_linkKeyMatcher, (match) {
      final link = match[0]!;
      final linkPrefixMatches = _linkKeyPrefixMatcher.allMatches(link);
      final linkPrefix = linkPrefixMatches.first[0]!;
      final formatterName = linkPrefixMatches.first[1];

      // Remove the leading @:, @.case: and the brackets
      final linkPlaceholder =
          link.replaceAll(linkPrefix, '').replaceAll(_bracketsMatcher, '');

      if (resolving.contains(linkPlaceholder)) {
        if (logging) {
          EasyLocalization.logger.warning(
              'Circular link: ${[...resolving, linkPlaceholder].join(' -> ')}');
        }
        return link;
      }

      var translated = _replaceLinks(
        _resolve(linkPlaceholder),
        logging: logging,
        resolving: [...resolving, linkPlaceholder],
      );

      if (translated.isEmpty) return link;

      if (formatterName != null) {
        if (_modifiers.containsKey(formatterName)) {
          translated = _modifiers[formatterName]!(translated);
        } else {
          if (logging) {
            EasyLocalization.logger.warning(
                'Undefined modifier $formatterName, available modifiers: ${_modifiers.keys.toString()}');
          }
        }
      }

      return translated;
    });
  }

  String _replaceArgs(String res, List<String>? args) {
    if (args == null || args.isEmpty) return res;
    for (var str in args) {
      res = res.replaceFirst(_replaceArgRegex, str);
    }
    return res;
  }

  String _replaceNamedArgs(String res, Map<String, String>? args) {
    if (args == null || args.isEmpty) return res;
    args.forEach((String key, String value) =>
        res = res.replaceAll(RegExp('{$key}'), value));
    return res;
  }

  static PluralRule? _pluralRule(String? locale, num howMany) {
    if (instance._ignorePluralRules) {
      return () => _pluralCaseFallback(howMany);
    }
    startRuleEvaluation(howMany);
    return pluralRules[locale];
  }

  static PluralCase _pluralCaseFallback(num value) {
    switch (value) {
      case 0:
        return PluralCase.ZERO;
      case 1:
        return PluralCase.ONE;
      case 2:
        return PluralCase.TWO;
      default:
        return PluralCase.OTHER;
    }
  }

  String plural(
    String key,
    num value, {
    List<String>? args,
    Map<String, String>? namedArgs,
    String? name,
    NumberFormat? format,
  }) {
    late String res;

    final pluralRule = _pluralRule(_locale.languageCode, value);
    final pluralCase = pluralRule != null ? pluralRule() : _pluralCaseFallback(value);

    switch (pluralCase) {
      case PluralCase.ZERO:
        res = _resolvePlural(key, 'zero');
        break;
      case PluralCase.ONE:
        res = _resolvePlural(key, 'one');
        break;
      case PluralCase.TWO:
        res = _resolvePlural(key, 'two');
        break;
      case PluralCase.FEW:
        res = _resolvePlural(key, 'few');
        break;
      case PluralCase.MANY:
        res = _resolvePlural(key, 'many');
        break;
      case PluralCase.OTHER:
        res = _resolvePlural(key, 'other');
        break;
      default:
        throw ArgumentError.value(value, 'howMany', 'Invalid plural argument');
    }

    final formattedValue = format == null ? '$value' : format.format(value);

    if (name != null) {
      namedArgs = {...?namedArgs, name: formattedValue};
    }
    res = _replaceNamedArgs(res, namedArgs);

    return _replaceArgs(res, args ?? [formattedValue]);
  }

  String _gender(String key, {required String gender}) {
    return _resolve('$key.$gender');
  }

  String _resolvePlural(String key, String subKey) {
    if (subKey == 'other') return _resolve('$key.other');

    final tag = '$key.$subKey';
    var resource = _resolve(tag, logging: false, fallback: _fallbackTranslations != null);
    if (resource == tag) {
      resource = _resolve('$key.other');
    }
    return resource;
  }

  String _resolve(String key, {bool logging = true, bool fallback = true}) {
    var resource = _translations?.get(key);
    if (resource == null ||
        (_useFallbackTranslationsForEmptyResources && resource.isEmpty)) {
      if (logging) {
        EasyLocalization.logger
            .warning(_keyNotFoundMessage('Localization', _translations, key));
      }
      if (_fallbackTranslations == null || !fallback) {
        return key;
      } else {
        resource = _fallbackTranslations?.get(key);
        if (resource == null ||
            (_useFallbackTranslationsForEmptyResources && resource.isEmpty)) {
          if (logging) {
            EasyLocalization.logger.warning(_keyNotFoundMessage(
                'Fallback localization', _fallbackTranslations, key));
          }
          return key;
        }
      }
    }
    return resource;
  }

  static const _pluralForms = {'zero', 'one', 'two', 'few', 'many', 'other'};
  static const _genderForms = {'male', 'female'};

  /// Says why [key] gave no text in [translations]: missing, or used in a
  /// way that does not match what it leads to.
  String _keyNotFoundMessage(
      String label, Translations? translations, String key) {
    final nestedKeys = translations?.nestedKeysOf(key);
    if (nestedKeys != null && nestedKeys.isNotEmpty) {
      if (nestedKeys.every(_pluralForms.contains)) {
        return "$label key [$key] holds plural forms: use plural('$key', count)";
      }
      if (nestedKeys.any(_genderForms.contains)) {
        return "$label key [$key] holds gender forms: "
            "use tr('$key', gender: ...)";
      }
      final shown = nestedKeys.length > 3
          ? '${nestedKeys.take(3).join(', ')}, ...'
          : nestedKeys.join(', ');
      final suggestion = translations?.firstTextKeyUnder(key);
      return '$label key [$key] leads to nested keys ($shown): '
          'use one of them${suggestion != null ? ', such as $suggestion' : ''}';
    }

    final nonTextType = translations?.nonTextTypeOf(key);
    if (nonTextType != null) {
      return '$label key [$key] is a $nonTextType, not a text';
    }

    final textKey = translations?.textKeyIn(key);
    if (textKey != null) {
      final form = key.substring(textKey.length + 1);
      if (_pluralForms.contains(form)) {
        return "$label key [$key] not found: [$textKey] is a text, "
            "use tr('$textKey') instead of plural()";
      }
      if (_genderForms.contains(form)) {
        return '$label key [$key] not found: [$textKey] is a text, '
            'remove the gender';
      }
      return '$label key [$key] not found: [$textKey] is a text';
    }

    return '$label key [$key] not found';
  }

  bool exists(String key) {
    return _translations?.get(key) != null;
  }
}
