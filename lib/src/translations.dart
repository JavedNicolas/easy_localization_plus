class Translations {
  final Map<String, dynamic>? _translations;
  final Map<String?, dynamic> _nestedKeysCache;

  Translations(this._translations) : _nestedKeysCache = {};

  /// The text of [key], or null when [key] is missing or leads to nested
  /// keys (such as plural or gender forms) instead of a text.
  String? get(String key) {
    String? returnValue;

    /// Try to look it up as a nested key
    if (isNestedKey(key)) {
      returnValue = getNested(key);
    }

    /// If we failed to find the key as a nested key, then fall back
    /// to looking it up like normal.
    if (returnValue == null) {
      var maybeValue = _translations?[key];
      if (maybeValue is String) returnValue = maybeValue;
    }

    return returnValue;
  }

  String? getNested(String key) {
    if (isNestedCached(key)) return _nestedKeysCache[key];

    final value = _getNestedValue(key);

    /// Only a text is cached and returned: a missing key or a key leading
    /// to nested keys gives null.
    if (value is! String) return null;

    cacheNestedKey(key, value);
    return value;
  }

  /// The names of the keys nested under [key], such as `zero`, `one` and
  /// `other` for plural forms, or null when [key] does not lead to nested
  /// keys.
  List<String>? nestedKeysOf(String key) {
    final value = _valueAt(key);
    return value is Map ? value.keys.map((key) => '$key').toList() : null;
  }

  /// The part of the dotted [key] that leads to a text, such as `title` for
  /// `title.other`, or null when no part of [key] does.
  String? textKeyIn(String key) {
    final parts = key.split('.');
    for (var i = parts.length - 1; i > 0; i--) {
      final prefix = parts.sublist(0, i).join('.');
      if (_valueAt(prefix) is String) return prefix;
    }
    return null;
  }

  /// The first key under [key] that leads to a text, such as
  /// `menu.group.label` for `menu`, or null when there is none. Only a key
  /// that [get] can read is returned: a nested key whose name contains a dot
  /// is skipped.
  String? firstTextKeyUnder(String key) {
    String? search(dynamic value, String path) {
      if (value is String) return get(path) != null ? path : null;
      if (value is Map) {
        for (final entry in value.entries) {
          final found = search(entry.value, '$path.${entry.key}');
          if (found != null) return found;
        }
      }
      return null;
    }

    final value = _valueAt(key);
    return value is Map ? search(value, key) : null;
  }

  /// The type of the value of [key] when it is not a text: `number`,
  /// `boolean` or `list`, or null for any other value.
  String? nonTextTypeOf(String key) {
    final value = _valueAt(key);
    if (value is num) return 'number';
    if (value is bool) return 'boolean';
    if (value is List) return 'list';
    return null;
  }

  dynamic _valueAt(String key) {
    final nestedValue = isNestedKey(key) ? _getNestedValue(key) : null;
    return nestedValue ?? _translations?[key];
  }

  /// The value at the dotted path [key], or null when a part of the path is
  /// missing or is a text, as `title` in `title.foo`.
  dynamic _getNestedValue(String key) {
    final keys = key.split('.');
    dynamic value = _translations![keys.first];

    for (var i = 1; i < keys.length; i++) {
      if (value is! Map<String, dynamic>) return null;
      value = value[keys[i]];
    }

    return value;
  }

  // bool has(String key) => isNestedKey(key)
  //     ? getNested(key) != null
  //     : _translations.containsKey(key);

  bool isNestedCached(String key) => _nestedKeysCache.containsKey(key);

  void cacheNestedKey(String key, String value) {
    if (!isNestedKey(key)) {
      throw Exception('Cannot cache a key that is not nested.');
    }

    _nestedKeysCache[key] = value;
  }

  bool isNestedKey(String key) =>
      !_translations!.containsKey(key) && key.contains('.');
}
