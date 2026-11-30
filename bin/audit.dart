import 'dart:io';

import 'package:args/args.dart';
import 'audit/audit_command.dart';

Future<void> main(List<String> args) async {
  final actual = args.isEmpty ? ['audit'] : args;
  var parser = ArgParser();

  parser.addOption('translations-dir', abbr: 't', defaultsTo: 'assets/translations');
  parser.addOption('source-dir', abbr: 's', defaultsTo: 'lib');
  parser.addFlag('show-warnings', abbr: 'w', defaultsTo: false);
  parser.addOption('class-name', abbr: 'c', defaultsTo: 'LocaleKeys');

  try {
    var argResults = parser.parse(actual);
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
