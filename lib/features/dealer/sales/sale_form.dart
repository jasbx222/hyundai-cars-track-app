import 'package:camera/camera.dart' show XFile;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/device/id_card/id_card_reader.dart';
import '../../../core/format/format.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/dealer.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../dealer_api.dart';
import '../dealer_providers.dart';
import 'buyer_rules.dart';

/// The buyer, the scans of the identity, the price and the offers.
class SaleForm extends ConsumerStatefulWidget {
  const SaleForm({
    super.key,
    required this.carId,
    required this.title,
    required this.chassis,
    required this.onConsignment,
    required this.onSaved,
    this.card,
    this.back,
    this.onReadAgain,
    this.previous,
  });

  final String carId;
  final String title;
  final String chassis;
  final bool onConsignment;
  final ValueChanged<String> onSaved;

  /// Set when the chip was read. The name and the number are then locked, unless the server would refuse them.
  final IdCard? card;

  /// The photo of the back of the card, when it was taken before this page.
  final XFile? back;
  final VoidCallback? onReadAgain;

  /// The sale that is being corrected.
  final Sale? previous;

  @override
  ConsumerState<SaleForm> createState() => _SaleFormState();
}

class _SaleFormState extends ConsumerState<SaleForm> {
  final _form = GlobalKey<FormState>();
  late final Sale? _previous = widget.previous;
  late final _name = TextEditingController(text: widget.card?.fullName ?? _previous?.buyerName);
  late final _nationalId = TextEditingController(text: widget.card?.nationalId ?? _previous?.nationalId);
  late final _phone = TextEditingController(text: _previous?.buyerPhone);
  late final _address = TextEditingController(text: _previous?.buyerAddress);
  late final _price = TextEditingController(text: switch (_previous?.salePrice) { final price? => dinars(price), null => null });
  late final _offers = <String, String>{for (final offer in _previous?.offers ?? const <SaleOffer>[]) offer.offerId: offer.name};
  XFile? _front;
  late XFile? _back = widget.back;

  /// Photos that already reached the server, so trying again does not send them twice.
  final _uploaded = <XFile, String>{};

  /// A chip that was read stays read while its name and number stay as they are.
  late final bool _locked = switch (widget.card) {
    final card? => nameProblem(card.fullName) == null && nationalIdProblem(card.nationalId) == null,
    null => _previous?.clientReportedNfc ?? false,
  };

  @override
  void dispose() {
    for (final controller in [_name, _nationalId, _phone, _address, _price]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<String?> _fileId(XFile? photo, String? kept) async => photo == null
      ? kept
      : _uploaded[photo] ??= await ref.read(filesApiProvider).upload(photo, FileCategory.buyerId);

  Future<void> _send() async {
    final missing = _back == null && _previous?.idBackFileId == null
        ? 'صوّر ظهر الهوية'
        : widget.onConsignment && _front == null && _previous?.idFrontFileId == null
            ? 'صوّر وجه الهوية'
            : null;
    final valid = _form.currentState!.validate();
    if (missing != null) return showMessage(context, missing, tone: Tone.danger);
    if (!valid) return showMessage(context, 'أكمل البيانات المؤشرة بالأحمر', tone: Tone.danger);

    String? id = _previous?.id;
    final sent = await attempt(context, () async {
      // Not the wait of a record: it hides the server's message inside another error.
      final [front, back] = await Future.wait([_fileId(_front, _previous?.idFrontFileId), _fileId(_back, _previous?.idBackFileId)]);
      final input = SaleInput(
        carId: widget.carId,
        buyerName: _name.text.trim(),
        nationalId: _nationalId.text.replaceAll(RegExp(r'[\s-]'), ''),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
        clientReportedNfc: _locked,
        idFrontFileId: front,
        idBackFileId: back,
        salePrice: DinarsInput.parse(_price.text),
        offerIds: [..._offers.keys],
      );
      final api = ref.read(dealerApiProvider);
      id == null ? id = await api.submitSale(input) : await api.correctSale(id!, input);
    });
    if (!sent || !mounted) return;
    ref.read(dataVersionProvider.notifier).changed();
    widget.onSaved(id!);
  }

  @override
  Widget build(BuildContext context) {
    final consignment = widget.onConsignment;
    return Form(
      key: _form,
      child: AppPage(
        title: _previous != null ? 'تعديل الطلب' : (consignment ? 'بيع سيارة أمانة' : 'تسجيل بيع'),
        bottom: [AppButton('إرسال للمبيعات', icon: AppIcon.share, onPressed: _send)],
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
            CarStrip(
                title: consignment ? '${widget.title} · أمانة' : 'بيع ${widget.title}',
                chassis: consignment ? shortChassis(widget.chassis) : widget.chassis,
                tone: consignment ? Tone.warn : null),
            if (_previous?.decisionNotes case final notes?) Notice('المطلوب من المبيعات', body: notes),
            if (consignment)
              const Notice('الأمانة تحتاج هوية العميل', body: 'امسح الهوية بالسكانر وأكمل البيانات — سعر البيع اختياري')
            else if (_locked)
              _CardOwner(_name.text, onReadAgain: widget.onReadAgain)
            else
              const Notice('أدخل بيانات المشتري كما في البطاقة',
                  body: 'سيظهر للمبيعات أن الاسم والرقم مُدخلان يدوياً', icon: AppIcon.infoCircle),
            // The photo of a card that was read is already here.
            if (!_locked || widget.back == null)
              Row(spacing: 8, children: [
                if (consignment)
                  Expanded(child: _scan('وجه الهوية', _front, _previous?.idFrontFileId, (photo) => _front = photo)),
                Expanded(child: _scan('ظهر الهوية', _back, _previous?.idBackFileId, (photo) => _back = photo)),
              ]),
            AppField(label: 'الاسم الثلاثي${_locked ? '' : ' *'}', controller: _name, readOnly: _locked, maxLength: 200, validator: nameProblem),
            AppField(
                label: 'رقم البطاقة الوطنية${_locked ? '' : ' *'}',
                controller: _nationalId,
                readOnly: _locked,
                keyboard: TextInputType.number,
                maxLength: 20,
                validator: nationalIdProblem),
            AppField(
                label: 'رقم الهاتف *', controller: _phone, hint: '07701234567', keyboard: TextInputType.phone, ltr: true, maxLength: 20, validator: phoneProblem),
            AppField(label: consignment ? 'عنوان السكن *' : 'عنوان السكن', controller: _address, maxLength: 500, validator: addressProblem),
            AppField(
              label: consignment ? 'سعر البيع (اختياري)' : 'سعر البيع للمشتري (د.ع)',
              controller: _price,
              keyboard: TextInputType.number,
              formatters: const [DinarsInput()],
              action: TextInputAction.done,
              validator: (value) => (DinarsInput.parse(value) ?? 0) > 0 || (consignment && value.isEmpty) ? null : 'اكتب سعر البيع',
            ),
            if (_locked) const Text('بيانات البطاقة تُقرأ من الشريحة ولا يمكن تعديلها.', style: AppText.caption),
            if (ref.watch(offersProvider).value case final offers? when offers.isNotEmpty || _offers.isNotEmpty) ...[
              PickerField<Offer>(
                label: 'العروض والخدمات',
                hint: 'إضافة عرض أو خدمة',
                options: () async => [...offers.where((offer) => !_offers.containsKey(offer.id))],
                labelOf: (offer) => '${offer.kind.label}: ${offer.name}',
                onPicked: (offer) => setState(() => _offers[offer.id] = offer.name),
              ),
              if (_offers.isNotEmpty)
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final MapEntry(key: id, value: name) in _offers.entries)
                    InputChip(
                      label: Text(name, style: AppText.caption.on(AppColors.fg)),
                      onDeleted: () => setState(() => _offers.remove(id)),
                      deleteButtonTooltipMessage: 'حذف',
                      deleteIcon: const AppIconView(AppIcon.closeX, size: 14),
                      backgroundColor: AppColors.soft,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                    ),
                ]),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _scan(String label, XFile? taken, String? kept, ValueChanged<XFile> onTaken) => PhotoTile(
        label: label,
        photo: taken,
        icon: AppIcon.scan,
        done: taken != null || kept != null,
        height: widget.onConsignment ? 96 : 72,
        hint: 'ضع البطاقة داخل الإطار',
        cardFrame: true,
        onTaken: (photo) => setState(() => onTaken(photo)),
      );
}

/// The buyer as the chip of the card names them.
class _CardOwner extends StatelessWidget {
  const _CardOwner(this.name, {this.onReadAgain});

  final String name;
  final VoidCallback? onReadAgain;

  @override
  Widget build(BuildContext context) => AppCard(
        fill: Tone.success.fill,
        rim: Tone.success.rim,
        child: Row(spacing: 12, children: [
          CircleAvatar(
              radius: 20, backgroundColor: AppColors.card, child: Text(name.isEmpty ? '؟' : name.characters.first, style: AppText.label.on(Tone.success.text))),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: AppText.label),
              const Text('من البطاقة الوطنية', style: AppText.caption),
            ]),
          ),
          if (onReadAgain case final again?)
            AppButton('قراءة جديدة', kind: ButtonKind.ghost, icon: AppIcon.refreshRight, expand: false, height: 40, onPressed: () async => again()),
        ]),
      );
}
