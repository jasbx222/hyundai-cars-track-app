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
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// The content, 12 apart. Use [body] instead for a list that scrolls on its own.
  final List<Widget> children;
  final Widget? body;
  final List<Widget> bottom;
  final Future<void> Function()? onRefresh;
  final bool showBack;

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
          PageHeader(title: title, subtitle: subtitle, actions: actions, showBack: showBack && Navigator.canPop(context)),
          Expanded(child: content),
        ]),
      ),
      // In this place, messages appear above the buttons and not over them. The inset keeps the buttons above the keyboard.
      bottomNavigationBar: bottom.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
                child: Column(mainAxisSize: MainAxisSize.min, spacing: 8, children: bottom),
              ),
            ),
    );
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.actions = const [], this.showBack = false});

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Row(spacing: 12, children: [
            if (showBack) HeaderButton(AppIcon.arrowRight, label: 'رجوع', onPressed: () => Navigator.maybePop(context)),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Semantics(header: true, child: Text(title, style: AppText.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (subtitle case final subtitle?) Text(subtitle, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            if (actions.isNotEmpty) Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: actions),
          ]),
        ),
      );
}

/// A picture, a title and a line of text in the middle of the page: empty lists, failures and finished steps.
class CenteredMessage extends StatelessWidget {
  const CenteredMessage({super.key, required this.title, this.body, this.icon = AppIcon.infoCircle, this.tone = Tone.info, this.children = const []});

  final String title;
  final String? body;
  final AppIcon icon;
  final Tone tone;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IconTile(icon, tone: tone, size: 96, iconSize: 48, circle: true),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: AppText.title),
          if (body case final body?) ...[
            const SizedBox(height: 8),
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
  } on ApiException catch (error) {
    if (context.mounted) showMessage(context, error.message, tone: Tone.danger);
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
