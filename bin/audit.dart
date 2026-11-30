import 'dart:io';

import 'package:args/args.dart';
import 'audit/audit_command.dart';

Future<void> main(List<String> args) async {
  final actual = args.isEmpty ? ['audit'] : args;
  var parser = ArgParser();

  parser.addFlag('help', abbr: 'h', negatable: false, help: 'Show this help.');
  parser.addOption('translations-dir',
      abbr: 't', defaultsTo: 'assets/translations', help: 'Folder containing the translation files.');
  parser.addOption('source-dir', abbr: 's', defaultsTo: 'lib', help: 'Folder containing the Dart code of the app.');
  parser.addFlag('show-warnings',
      abbr: 'w', defaultsTo: false, help: 'Also list the keys built with variables, which cannot be checked.');
  parser.addOption('class-name',
      abbr: 'c', defaultsTo: 'LocaleKeys', help: 'Name of the keys class, if it was generated with generate --class-name.');

  try {
    var argResults = parser.parse(actual);
    if (argResults['help'] as bool) {
      stdout.writeln('Lists the translation keys used in the code that are missing from a translation file, or misused.');
      stdout.writeln();
      stdout.writeln('Usage: dart run easy_localization_plus:audit [options]');
      stdout.writeln();
      stdout.writeln(parser.usage);
      return;
    }
    final transDir = argResults['translations-dir'] as String;
    final srcDir = argResults['source-dir'] as String;
    final showWarnings = argResults['show-warnings'] as bool;
    final keysClassName = argResults['class-name'] as String;

    if (!Directory(transDir).existsSync()) {
      stderr.writeln('Error: Translation directory "$transDir" does not exist.');
      exitCode = 1;
      return;
    }

    if (!Directory(srcDir).existsSync()) {
      stderr.writeln('Error: Source directory "$srcDir" does not exist.');
      exitCode = 1;
      return;
    }

    final hasErrors = await AuditCommand().run(
      transDir: transDir,
      srcDir: srcDir,
      showWarnings: showWarnings,
      keysClassName: keysClassName,
    );
    // exitCode rather than exit(): the report written to stderr is flushed
    // before the process ends.
    if (hasErrors) exitCode = 1;
  } catch (e) {
    stderr.writeln('Error: $e');
    exitCode = 1;
  }
}
