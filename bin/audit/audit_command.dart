import 'dart:io';
import 'key_parser.dart';

const _pluralForms = {'zero', 'one', 'two', 'few', 'many', 'other'};
const _genderForms = {'male', 'female'};

/// A key used in the code that does not lead to what its use expects.
class MisusedKey {
  const MisusedKey(this.key, this.reason);

  final String key;

  /// What is wrong and how to fix it, such as
  /// `holds plural forms, use plural()`.
  final String reason;

  @override
  String toString() => '$key: $reason';
}

/// The audit of one language: [missing] keys do not exist, [misused] keys
/// exist but not in the form their use expects, [withVariables] keys are
/// built at runtime (`'error.$code'`) and cannot be checked.
class LanguageAudit {
  final missing = <String>[];
  final misused = <MisusedKey>[];
  final withVariables = <String>[];

  bool get hasErrors => missing.isNotEmpty || misused.isNotEmpty;
}

/// Checks the keys [used] in the code against the keys of one language,
/// [translationKeys], whose entries are the dotted paths of its texts.
/// [nonTextKeys] gives the keys of the language whose value is not a text,
/// with the type of the value (`number`, `boolean` or `list`).
LanguageAudit auditLanguage(
  Set<String> translationKeys,
  Map<String, Set<KeyUsage>> used, {
  String keysClassName = 'LocaleKeys',
  Map<String, String> nonTextKeys = const {},
}) {
  final audit = LanguageAudit();
  final allKeys = {...translationKeys, ...nonTextKeys.keys};

  for (final entry in used.entries) {
    final key = entry.key;
    for (final usage in entry.value) {
      if (usage == KeyUsage.generatedKey) {
        if (_isGeneratedKeyName(key, translationKeys)) continue;

        final nonTextKey = _generatedNonTextKey(key, nonTextKeys);
        if (nonTextKey != null) {
          audit.misused.add(MisusedKey(nonTextKey, _notATextReason(nonTextKeys[nonTextKey]!)));
        } else if (_isGeneratedKeyName(key, nonTextKeys.keys.toSet())) {
          audit.misused.add(MisusedKey('$keysClassName.$key', 'only leads to values that are not texts'));
        } else {
          audit.missing.add('$keysClassName.$key');
        }
        continue;
      }

      if (key.contains('\$')) {
        if (!translationKeys.contains(key) && _nestedKeysOf(key, translationKeys).isEmpty) {
          audit.withVariables.add(key);
        }
        continue;
      }

      switch (usage) {
        case KeyUsage.text:
          _checkText(key, translationKeys, nonTextKeys, allKeys, audit);
          break;
        case KeyUsage.plural:
          _checkPlural(key, translationKeys, nonTextKeys, audit);
          break;
        case KeyUsage.gender:
          _checkGender(key, translationKeys, nonTextKeys, audit);
          break;
        case KeyUsage.generatedKey:
          break;
      }
    }
  }

  return audit;
}

String _notATextReason(String type) => 'is a $type, not a text';

void _checkText(
  String key,
  Set<String> translationKeys,
  Map<String, String> nonTextKeys,
  Set<String> allKeys,
  LanguageAudit audit,
) {
  if (translationKeys.contains(key)) return;

  final type = nonTextKeys[key];
  if (type != null) {
    audit.misused.add(MisusedKey(key, _notATextReason(type)));
    return;
  }

  final nestedKeys = _nestedKeysOf(key, allKeys);
  if (nestedKeys.isEmpty) {
    audit.missing.add(key);
  } else if (nestedKeys.every(_pluralForms.contains)) {
    audit.misused.add(MisusedKey(key, 'holds plural forms, use plural()'));
  } else if (nestedKeys.any(_genderForms.contains)) {
    audit.misused.add(MisusedKey(key, 'holds gender forms, use tr() with a gender'));
  } else {
    final textKey = translationKeys.firstWhere((translationKey) => translationKey.startsWith('$key.'),
        orElse: () => '$key.${nestedKeys.first}');
    audit.misused.add(MisusedKey(key, 'leads to nested keys, use one of them, such as $textKey'));
  }
}

void _checkPlural(
  String key,
  Set<String> translationKeys,
  Map<String, String> nonTextKeys,
  LanguageAudit audit,
) {
  if (translationKeys.contains('$key.other')) {
    for (final form in _pluralForms) {
      final formType = nonTextKeys['$key.$form'];
      if (formType != null) audit.misused.add(MisusedKey('$key.$form', _notATextReason(formType)));
    }
    return;
  }

  final otherType = nonTextKeys['$key.other'];
  final type = nonTextKeys[key];
  if (otherType != null) {
    audit.misused.add(MisusedKey('$key.other', _notATextReason(otherType)));
  } else if (translationKeys.contains(key)) {
    audit.misused.add(MisusedKey(key, 'is a text, used with plural(), use tr()'));
  } else if (type != null) {
    audit.misused.add(MisusedKey(key, _notATextReason(type)));
  } else {
    audit.missing.add('$key.other');
  }
}

void _checkGender(
  String key,
  Set<String> translationKeys,
  Map<String, String> nonTextKeys,
  LanguageAudit audit,
) {
  if (translationKeys.contains(key)) {
    audit.misused.add(MisusedKey(key, 'is a text, used with a gender, remove the gender'));
    return;
  }

  final type = nonTextKeys[key];
  if (type != null) {
    audit.misused.add(MisusedKey(key, _notATextReason(type)));
    return;
  }

  for (final form in _genderForms) {
    final formKey = '$key.$form';
    final formType = nonTextKeys[formKey];
    if (translationKeys.contains(formKey)) continue;
    if (formType != null) {
      audit.misused.add(MisusedKey(formKey, _notATextReason(formType)));
    } else {
      audit.missing.add(formKey);
    }
  }
}

/// The names of the keys nested right under [key], such as `zero`, `one`
/// and `other` for plural forms.
List<String> _nestedKeysOf(String key, Set<String> translationKeys) {
  final prefix = '$key.';
  final nestedKeys = <String>{};
  for (final translationKey in translationKeys) {
    if (translationKey.startsWith(prefix)) {
      nestedKeys.add(translationKey.substring(prefix.length).split('.').first);
    }
  }
  return nestedKeys.toList();
}

/// Whether [name], a member of the generated keys class, names an existing
/// key. The generator names a key after its dotted path with the dots
/// replaced by underscores, for texts and for the keys holding nested keys,
/// but not for the plural and gender forms themselves (`money.other`).
/// The key whose value is not a text and that [name], a member of the
/// generated keys class, names, or null when there is none.
String? _generatedNonTextKey(String name, Map<String, String> nonTextKeys) {
  for (final key in nonTextKeys.keys) {
    final parts = key.split('.');
    final isForm = parts.length > 1 && (_pluralForms.contains(parts.last) || _genderForms.contains(parts.last));
    if (!isForm && parts.join('_') == name) return key;
  }
  return null;
}

bool _isGeneratedKeyName(String name, Set<String> translationKeys) {
  for (final translationKey in translationKeys) {
    final parts = translationKey.split('.');
    for (var i = 1; i <= parts.length; i++) {
      final isForm = i > 1 && (_pluralForms.contains(parts[i - 1]) || _genderForms.contains(parts[i - 1]));
      if (!isForm && parts.sublist(0, i).join('_') == name) return true;
    }
  }
  return false;
}

class AuditCommand {
  /// Runs the audit and returns whether it found missing or misused keys, or
  /// translation files it could not read.
  Future<bool> run({
    required String transDir,
    required String srcDir,
    required bool showWarnings,
    String keysClassName = 'LocaleKeys',
  }) async {
    final translationDir = Directory(transDir);
    final sourceDir = Directory(srcDir);

    if (!translationDir.existsSync()) {
      stderr.writeln('Error: Translation directory "$transDir" does not exist.');
      return true;
    }

    if (!sourceDir.existsSync()) {
      stderr.writeln('Error: Source directory "$srcDir" does not exist.');
      return true;
    }

    final keyParser = KeyParser();
    final fileErrors = <String, String>{};
    final nonTextKeys = <String, Map<String, String>>{};
    final allTranslations =
        await keyParser.parseKeysInTranslationsDir(translationDir, errors: fileErrors, nonTextKeys: nonTextKeys);
    final usedKeys = keyParser.parseKeysInSourceDir(sourceDir, keysClassName: keysClassName);

    return _report(allTranslations, fileErrors, nonTextKeys, usedKeys,
        showWarnings: showWarnings, keysClassName: keysClassName);
  }

  bool _report(
    Map<String, Set<String>> allTranslations,
    Map<String, String> fileErrors,
    Map<String, Map<String, String>> nonTextKeys,
    Map<String, Set<KeyUsage>> usedKeys, {
    required bool showWarnings,
    required String keysClassName,
  }) {
    stderr.writeln('=== Keys Audit ===');

    var hasErrors = false;
    for (var lang in fileErrors.keys) {
      hasErrors = true;
      stderr.writeln('\nLanguage: $lang');
      stderr.writeln('  ❌ Cannot read the translation file: ${fileErrors[lang]}');
    }

    for (var lang in allTranslations.keys) {
      final audit = auditLanguage(allTranslations[lang]!, usedKeys,
          keysClassName: keysClassName, nonTextKeys: nonTextKeys[lang] ?? const {});
      hasErrors = hasErrors || audit.hasErrors;

      stderr.writeln('\nLanguage: $lang');
      if (!audit.hasErrors && (audit.withVariables.isEmpty || !showWarnings)) {
        stderr.writeln('  ✅ all good!');
      }

      if (audit.missing.isNotEmpty) {
        stderr.writeln('  🔴 Missing (${audit.missing.length}):');
        for (var key in audit.missing) {
          stderr.writeln('    – $key');
        }
      }

      if (audit.misused.isNotEmpty) {
        stderr.writeln('  🟠 Misused (${audit.misused.length}):');
        for (var misusedKey in audit.misused) {
          stderr.writeln('    – $misusedKey');
        }
      }

      if (audit.withVariables.isNotEmpty && showWarnings) {
        stderr.writeln('  🟡 Missing with variables (${audit.withVariables.length}):');
        stderr.writeln('    These keys may not be missing as they contain variables that cannot be verified.');
        for (var key in audit.withVariables) {
          stderr.writeln('    – $key');
        }
      }
    }

    if (hasErrors) stderr.writeln('\n');
    return hasErrors;
  }
}
