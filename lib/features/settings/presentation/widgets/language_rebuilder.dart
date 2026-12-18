import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/language_cubit.dart';

/// Wraps the app: builds it with the current [Locale] and, when the
/// language changes, rebuilds every widget below in place.
///
/// Needs a [LanguageCubit] above it.
class LanguageRebuilder extends StatelessWidget {
  const LanguageRebuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, Locale locale) builder;

  @override
  Widget build(BuildContext context) {
    return BlocListener<LanguageCubit, String>(
      listener: (context, _) => rebuildAllWidgets(context),
      child: BlocBuilder<LanguageCubit, String>(
        builder: (context, language) => builder(context, Locale(language)),
      ),
    );
  }
}

/// Rebuilds every widget below [context], in place.
///
/// Widgets read the static `Strings` (not an InheritedWidget), so nothing
/// would notice a language change on its own. Marking each element dirty
/// re-runs every build method (const widgets included) while keeping all
/// elements and their State: navigation, scroll positions and typed text
/// survive. Hot reload does the same; a language switch is rare, so one
/// full rebuild is cheap enough.
void rebuildAllWidgets(BuildContext context) {
  void markDirty(Element element) {
    element.markNeedsBuild();
    element.visitChildren(markDirty);
  }

  context.visitChildElements(markDirty);
}
