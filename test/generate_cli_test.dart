import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Future<ProcessResult> generate(List<String> args) =>
    Process.run('dart', ['run', 'easy_localization_plus:generate', ...args]);

void main() {
  const timeout = Timeout(Duration(minutes: 2));

  test('generate exits with code 1 when the source folder does not exist',
      () async {
    final result = await generate(['-S', 'does_not_exist']);

    expect(result.exitCode, 1);
    expect(result.stderr,
        contains('Source folder does not exist: ${Directory.current.path}'));
  }, timeout: timeout);

  test('generate reports an invalid option without a stack trace', () async {
    final result = await generate(['-f', 'csv']);
    final output = '${result.stdout}${result.stderr}';

    expect(result.exitCode, 1);
    expect(output, contains('"csv" is not an allowed value'));
    expect(output, isNot(contains('Unhandled exception')));
  }, timeout: timeout);

  test('generate --help works with other options', () async {
    final result = await generate(['-f', 'keys', '--help']);

    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    expect(result.stdout, contains('--source-dir'));
  }, timeout: timeout);

  test('generate reports an invalid JSON file with exit code 1', () async {
    final dir = Directory.systemTemp.createTempSync('generate_invalid_json');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/en.json').writeAsStringSync('{"title": ');

    final result =
        await generate(['-S', dir.path, '-O', dir.path, '-f', 'keys']);
    final output = '${result.stdout}${result.stderr}';

    expect(result.exitCode, 1, reason: output);
    expect(output, contains('Error: FormatException'));
    expect(output, isNot(contains('Unhandled exception')));
  }, timeout: timeout);

  test('generate reports a source folder it cannot read with exit code 1',
      () async {
    final dir = Directory.systemTemp.createTempSync('generate_unreadable');
    final source = Directory('${dir.path}/langs')..createSync();
    await Process.run('chmod', ['000', source.path]);
    addTearDown(() async {
      await Process.run('chmod', ['755', source.path]);
      dir.deleteSync(recursive: true);
    });

    final result = await generate(['-S', source.path, '-O', dir.path]);
    final output = '${result.stdout}${result.stderr}';

    expect(result.exitCode, 1, reason: output);
    expect(output, contains('Error:'));
    expect(output, isNot(contains('Unhandled exception')));
  }, timeout: timeout, testOn: 'mac-os || linux');
}
