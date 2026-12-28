import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../providers.dart';
import '../../dealer/sales/buyer_rules.dart';
import '../auth_controller.dart';

/// The name and the phone of the signed-in person. The rest of the account belongs to the company.
class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final _form = GlobalKey<FormState>();
  late final _me = (ref.read(authControllerProvider) as SignedIn).me;
  late final _name = TextEditingController(text: _me.fullName);
  late final _phone = TextEditingController(text: _me.phone);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final phone = _phone.text.trim();
    final saved = await attempt(context, () => ref.read(authControllerProvider.notifier).updateProfile(_name.text.trim(), phone.isEmpty ? null : phone));
    if (!saved || !mounted) return;
    showMessage(context, 'تم حفظ البيانات');
    context.pop();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: AppPage(
          title: 'بياناتي',
          bottom: [AppButton('حفظ', icon: AppIcon.checkmark, onPressed: _save)],
          children: [
            const SizedBox(height: 4),
            if (_me.dealerName case final dealer?) AppField(label: 'المعرض', initialValue: '$dealer · ${_me.dealerNumber}', readOnly: true),
            if (_me.warehouseName case final warehouse?) AppField(label: 'المخزن', initialValue: warehouse, readOnly: true),
            AppField(label: 'الاسم *', controller: _name, maxLength: 200, validator: (value) => value.isEmpty ? 'اكتب الاسم' : null),
            AppField(
                label: 'رقم الهاتف',
                controller: _phone,
                keyboard: TextInputType.phone,
                ltr: true,
                maxLength: 20,
                action: TextInputAction.done,
                validator: (value) => value.isEmpty ? null : phoneProblem(value)),
          ],
        ),
      );
}
