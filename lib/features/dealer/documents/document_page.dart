import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/files/pdf_actions.dart';
import '../../../core/format/format.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/signature_sheet.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/dealer.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../../auth/auth_controller.dart';
import '../dealer_providers.dart';

/// A transfer document with its signatures. The PDF is made by the server.
class DocumentPage extends ConsumerWidget {
  const DocumentPage(this.documentId, {super.key});

  final String documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = ref.watch(documentProvider(documentId));
    final api = ref.read(dealerApiProvider);
    return AppPage(
      title: document.value?.kindName ?? 'مستند النقل',
      subtitle: document.value?.number,
      actions: [
        if (document.value case final value?) ...[
          HeaderButton(AppIcon.download, label: 'حفظ PDF', onPressed: () => savePdf(context, value.number, () => api.documentPdf(documentId))),
          HeaderButton(AppIcon.share, label: 'مشاركة PDF', onPressed: () => sharePdf(context, value.number, () => api.documentPdf(documentId))),
        ],
      ],
      onRefresh: () => reload(context, ref, documentProvider(documentId).future),
      bottom: [
        if (document.value case final value? when !value.signedBy(SigningParty.dealer))
          AppButton('توقيع المستند', icon: AppIcon.edit, onPressed: () => _sign(context, ref, value)),
      ],
      body: AsyncView(
        document,
        onRetry: () => ref.invalidate(documentProvider(documentId)),
        builder: (document) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          FactCard(facts: [
            Fact('رقم المستند', document.number, ltr: true),
            Fact('النوع', document.kindName),
            Fact('التاريخ', dayAndTime(document.issuedAt)),
            Fact('الفاتورة', document.invoiceNumber, ltr: true),
            if (document.buyerName case final buyer?) Fact('المشتري', buyer),
          ]),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
              const Text('التواقيع', style: AppText.section),
              if (document.signatures.isEmpty) Text('لم يوقّع أحد بعد', style: AppText.sm.on(AppColors.muted)),
              for (final signature in document.signatures)
                Row(spacing: 12, children: [
                  const IconTile(AppIcon.checkCircle, tone: Tone.success, size: 36, iconSize: 18),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(signature.signerName, style: AppText.label),
                      Text('${signature.partyName} · ${dayAndTime(signature.signedAt)}', style: AppText.caption),
                    ]),
                  ),
                ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Future<void> _sign(BuildContext context, WidgetRef ref, TransferDocument document) async {
    final me = switch (ref.read(authControllerProvider)) { SignedIn(:final me) => me, _ => null };
    final signature = await askForSignature(context, name: me?.fullName ?? '');
    if (signature == null || !context.mounted) return;
    final signed = await attempt(context, () async {
      final fileId = await ref.read(filesApiProvider).upload(signature.image, FileCategory.signature);
      await ref.read(dealerApiProvider).sign(document.id, SigningParty.dealer, signature.name, signatureFileId: fileId);
    });
    if (!signed) return;
    ref.read(dataVersionProvider.notifier).changed();
    if (context.mounted) showMessage(context, 'تم التوقيع على المستند');
  }
}
