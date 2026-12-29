import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../core/widgets/tabs.dart';
import '../../../models/session.dart';
import '../../../providers.dart';
import '../auth_controller.dart';
import 'splash_page.dart';

/// Dealers and warehouse keepers share the app. The person says here which of the two they are.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _userName = TextEditingController();
  final _password = TextEditingController();
  AccountType? _picked;
  bool _hidden = true;
  String? _error;

  AccountType get _type => _picked ?? ref.read(lastAccountTypeProvider).value ?? AccountType.dealer;

  @override
  void initState() {
    super.initState();
    _error = switch (ref.read(authControllerProvider)) { SignedOut(:final reason) => reason, _ => null };
  }

  @override
  void dispose() {
    _userName.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    try {
      await ref.read(authControllerProvider.notifier).login(_type, _userName.text.trim(), _password.text);
      TextInput.finishAutofillContext();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(lastAccountTypeProvider);
    final type = _type;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Form(
            key: _form,
            child: AutofillGroup(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
                  decoration: const BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.all(Radius.circular(28))),
                  child: Column(spacing: 16, children: [
                    Image.asset('assets/images/logo.png', width: 200, semanticLabel: 'هيونداي'),
                    AspectRatio(
                      aspectRatio: 3 / 2,
                      child: LayoutBuilder(
                        builder: (_, box) =>
                            CarPicture(type == AccountType.dealer ? 'Tucson' : 'Santa Fe', width: box.maxWidth, height: box.maxHeight, radius: 16),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 24),
                Text(type.slogan, style: AppText.figure),
                const SizedBox(height: 4),
                Text('${type.appName} — ${type.loginHint}', style: AppText.sm.on(AppColors.muted)),
                const SizedBox(height: 16),
                SegmentedTabs(
                  items: [for (final item in AccountType.values) (value: item, label: item.label, count: null)],
                  selected: type,
                  onSelected: (value) => setState(() {
                    _picked = value;
                    _error = null;
                  }),
                ),
                const SizedBox(height: 12),
                AppField(
                  label: type.userNameLabel,
                  controller: _userName,
                  keyboard: type == AccountType.dealer ? TextInputType.number : TextInputType.text,
                  autofill: const [AutofillHints.username],
                  maxLength: 100,
                  validator: (value) => value.isEmpty ? 'اكتب ${type.userNameLabel}' : null,
                ),
                const SizedBox(height: 12),
                AppField(
                  label: 'كلمة المرور',
                  controller: _password,
                  obscure: _hidden,
                  icon: AppIcon.show,
                  iconLabel: _hidden ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                  onIcon: () => setState(() => _hidden = !_hidden),
                  action: TextInputAction.done,
                  autofill: const [AutofillHints.password],
                  maxLength: 200,
                  validator: (value) => value.isEmpty ? 'اكتب كلمة المرور' : null,
                  onSubmitted: (_) => _login(),
                ),
                if (_error case final error?) ...[const SizedBox(height: 12), Notice(error, tone: Tone.danger)],
                const SizedBox(height: 12),
                AppButton('دخول', onPressed: _login),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
