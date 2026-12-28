import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../providers.dart';

/// Opened from the account page, and first of all when the account still has the password an admin gave it.
class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key, this.forced = false});

  final bool forced;

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _repeat = TextEditingController();
  bool _hidden = true;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final saved = await attempt(context, () => ref.read(authControllerProvider.notifier).changePassword(_current.text, _new.text));
    if (!saved || !mounted) return;
    showMessage(context, 'تم تغيير كلمة المرور');
    if (!widget.forced) context.pop();
  }

  AppField _field(String label, TextEditingController controller, String? Function(String) validator, {String? autofill}) => AppField(
        label: label,
        controller: controller,
        obscure: _hidden,
        ltr: true,
        icon: AppIcon.show,
        iconLabel: _hidden ? 'إظهار' : 'إخفاء',
        onIcon: () => setState(() => _hidden = !_hidden),
        autofill: autofill == null ? null : [autofill],
        maxLength: 200,
        validator: validator,
      );

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: AppPage(
          title: 'تغيير كلمة المرور',
          bottom: [
            AppButton('حفظ كلمة المرور', icon: AppIcon.checkmark, onPressed: _save),
            if (widget.forced)
              AppButton('تسجيل الخروج', kind: ButtonKind.ghost, onPressed: () => ref.read(authControllerProvider.notifier).logout()),
          ],
          children: [
            if (widget.forced)
              const Notice('اختر كلمة مرور خاصة بك', body: 'كلمة المرور الحالية مؤقتة، غيّرها حتى تبدأ العمل', tone: Tone.info, icon: AppIcon.lock),
            _field('كلمة المرور الحالية', _current, (value) => value.isEmpty ? 'اكتب كلمة المرور الحالية' : null, autofill: AutofillHints.password),
            _field('كلمة المرور الجديدة', _new, (value) => passwordProblem(value, _current.text), autofill: AutofillHints.newPassword),
            _field('تكرار كلمة المرور الجديدة', _repeat, (value) => value == _new.text.trim() ? null : 'الكلمتان غير متطابقتين'),
            Text('8 أحرف على الأقل، فيها أحرف وأرقام.', style: AppText.caption),
          ],
        ),
      );
}

/// The rule of the server, checked here first.
String? passwordProblem(String value, String current) {
  if (value.length < 8) return 'كلمة المرور 8 أحرف على الأقل';
  if (!value.contains(RegExp(r'\p{L}', unicode: true)) || !value.contains(RegExp(r'\d'))) return 'يجب أن تحتوي أحرفاً وأرقاماً';
  if (value == current) return 'اختر كلمة مرور مختلفة عن الحالية';
  return null;
}
