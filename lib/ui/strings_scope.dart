import 'package:material_ui/material_ui.dart';

import '../core/strings.dart';

/// Provides localized strings to the widget tree and rebuilds on locale change.
class StringsScope extends InheritedWidget {
  const StringsScope({super.key, required this.strings, required super.child});

  final Strings strings;

  static Strings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StringsScope>();
    assert(scope != null, 'StringsScope not found in widget tree');
    return scope!.strings;
  }

  @override
  bool updateShouldNotify(StringsScope oldWidget) =>
      oldWidget.strings.isAr != strings.isAr;
}
