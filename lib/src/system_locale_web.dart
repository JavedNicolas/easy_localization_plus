import 'dart:ui' show PlatformDispatcher;

import 'package:intl/intl.dart';

/// The locale of the browser, as Flutter reads it, such as `fr_FR`. Also
/// sets `Intl.systemLocale`.
///
/// Reads it through Flutter rather than `package:intl/intl_browser.dart`,
/// which imports `dart:html` up to intl 0.19 and so does not compile to
/// WebAssembly.
Future<String> findSystemLocale() async {
  Intl.systemLocale = Intl.canonicalizedLocale(
      PlatformDispatcher.instance.locale.toLanguageTag());
  return Intl.systemLocale;
}
