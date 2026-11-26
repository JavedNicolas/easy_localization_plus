import 'package:intl/intl_standalone.dart' as intl;

/// The locale of the system, read from the operating system, such as
/// `fr_FR`. Also sets `Intl.systemLocale`.
Future<String> findSystemLocale() => intl.findSystemLocale();
