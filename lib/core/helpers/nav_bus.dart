import 'package:flutter/foundation.dart';

/// Lets a dashboard card open another tab (and optionally a filter on it).
class NavBus {
  NavBus._();

  static final ValueNotifier<String?> goTo = ValueNotifier<String?>(null);
  static final Map<String, String> _filters = {};

  static void open(String tab, {String? filter}) {
    if (filter != null) {
      _filters[tab] = filter;
    } else {
      _filters.remove(tab);
    }
    goTo.value = null;
    goTo.value = tab;
  }

  /// The page calls this once when it opens, to read the requested filter.
  static String? takeFilter(String tab) => _filters.remove(tab);
}
