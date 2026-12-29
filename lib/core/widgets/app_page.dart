import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../api/api_exception.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';
import 'app_icon.dart';

/// Header, scrolling content and an optional button bar at the bottom.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.children = const [],
    this.body,
    this.bottom = const [],
    this.onRefresh,
    this.showBack = true,
    this.onTitle,
  });

  /// Empty on the pages that only say that a step is finished: they have no header.
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// The content, 12 apart. Use [body] instead for a list that scrolls on its own.
  final List<Widget> children;
  final Widget? body;
  final List<Widget> bottom;
  final Future<void> Function()? onRefresh;
  final bool showBack;

  /// For the greeting, which opens the account of the person.
  final VoidCallback? onTitle;

  @override
  Widget build(BuildContext context) {
    Widget content = body ??
        ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: children.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, index) => children[index],
        );
    if (onRefresh case final refresh?) content = RefreshIndicator(onRefresh: refresh, child: content);

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          if (title.isNotEmpty) 
            PageHeader(title: title, subtitle: subtitle, actions: actions, onTitle: onTitle, showBack: showBack && Navigator.canPop(context)),
          Expanded(child: content),
        ]),
      ),
      // In this place, messages appear above the buttons and not over them. The inset keeps the buttons above the keyboard.
      bottomNavigationBar: bottom.isEmpty
          ? null
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 4 + MediaQuery.viewInsetsOf(context).bottom),
                child: Column(mainAxisSize: MainAxisSize.min, spacing: 8, children: bottom),
              ),
            ),
    );
  }
}

/// Shows one thing in the middle of the visible page, and the details below it when the person scrolls.
class CenteredFirst extends StatelessWidget {
  const CenteredFirst({super.key, required this.first, this.below = const []});

  /// 24 apart.
  final List<Widget> first;

  /// 12 apart.
  final List<Widget> below;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, page) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), children: [
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: math.max(0, page.maxHeight - 16)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 24, children: first),
          ),
          // Out of sight until the person scrolls.
          if (below.isNotEmpty) const SizedBox(height: 12),
          for (final child in below) Padding(padding: const EdgeInsets.only(bottom: 12), child: child),
        ]),
      );
}

class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.actions = const [], this.onTitle, this.showBack = false});

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final VoidCallback? onTitle;
  final bool showBack;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Row(spacing: 12, children: [
            if (showBack) HeaderButton(AppIcon.arrowRight, label: 'رجوع', onPressed: () => Navigator.maybePop(context)),
            Expanded(
              child: GestureDetector(
                onTap: onTitle,
                behavior: HitTestBehavior.opaque,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Semantics(header: true, child: Text(title, style: AppText.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (subtitle case final subtitle?) Text(subtitle, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
            ),
            if (actions.isNotEmpty) Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: actions),
          ]),
        ),
      );
}

/// A picture, a title and a line of text in the middle of the page: empty lists, failures and finished steps.
class CenteredMessage extends StatelessWidget {
  const CenteredMessage({super.key, required this.title, this.body, this.icon = AppIcon.infoCircle, this.tone = Tone.info, this.children = const []})
      : _padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 32);

  /// Without the space around it, for a page that sets its own.
  const CenteredMessage.plain({super.key, required this.title, this.body, this.icon = AppIcon.infoCircle, this.tone = Tone.info, this.children = const []})
      : _padding = EdgeInsets.zero;

  final String title;
  final String? body;
  final AppIcon icon;
  final Tone tone;
  final List<Widget> children;
  final EdgeInsets _padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: _padding,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IconTile(icon, tone: tone, size: 96, iconSize: 48, circle: true),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: AppText.title),
          if (body case final body?) ...[
            const SizedBox(height: 12),
            Text(body, textAlign: TextAlign.center, style: AppText.sm.on(AppColors.muted)),
          ],
          for (final child in children) ...[const SizedBox(height: 16), child],
        ]),
      );
}

class ErrorMessage extends StatelessWidget {
  const ErrorMessage(this.error, {super.key, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => CenteredMessage(
        icon: AppIcon.danger,
        tone: Tone.danger,
        title: 'تعذّر التحميل',
        body: messageOf(error),
        children: [
          AppButton('إعادة المحاولة', kind: ButtonKind.secondary, icon: AppIcon.refreshRight, expand: false, onPressed: () async => onRetry()),
        ],
      );
}

String messageOf(Object error) => error is ApiException ? error.message : 'حدث خطأ غير متوقع، حاول لاحقاً';

/// Runs an action of a button and shows its error to the person.
Future<bool> attempt(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } on Exception catch (error, stack) {
    // Not an answer of the server, so a part of the phone failed.
    if (error is! ApiException) FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack, library: 'hyundai_track'));
    if (context.mounted) showMessage(context, messageOf(error), tone: Tone.danger);
    return false;
  }
}

void showMessage(BuildContext context, String text, {Tone tone = Tone.success}) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(
    content: Text(text, style: AppText.sm.on(AppColors.onPrimary)),
    backgroundColor: tone == Tone.danger ? AppColors.danger : AppColors.primary,
    margin: const EdgeInsets.all(16),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(AppRadius.card)),
  ));
