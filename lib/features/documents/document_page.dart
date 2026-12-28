import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/files/pdf_actions.dart';
import '../../core/format/format.dart';
import '../../core/refresh.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_page.dart';
import '../../core/widgets/loading.dart';
import '../../core/widgets/signature_sheet.dart';
import '../../core/widgets/surfaces.dart';
import '../../models/document.dart';
import '../../models/enums.dart';
import '../../providers.dart';
import '../auth/auth_controller.dart';

final documentProvider = FutureProvider.autoDispose.family<TransferDocument, String>((ref, id) {
  ref.watch(dataVersionProvider);
  return ref.watch(documentsApiProvider).read(id);
});

/// A transfer document with its signatures. The PDF is made by the server.
class DocumentPage extends ConsumerWidget {
  const DocumentPage(this.documentId, {super.key});

  final String documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = ref.watch(documentProvider(documentId));
    final api = ref.read(documentsApiProvider);
    return AppPage(
      title: document.value?.kindName ?? 'مستند النقل',
      subtitle: document.value?.number,
      actions: [
        if (document.value case final value?) ...[
          HeaderButton(AppIcon.download, label: 'حفظ PDF', onPressed: () => savePdf(context, value.number, () => api.pdf(documentId))),
          HeaderButton(AppIcon.share, label: 'مشاركة PDF', onPressed: () => sharePdf(context, value.number, () => api.pdf(documentId))),
        ],
      ],
      onRefresh: () => reload(context, ref, documentProvider(documentId).future),
      bottom: [
        if (document.value case final value?)
          for (final (index, party) in api.parties.where((party) => !value.signedBy(party)).indexed)
            AppButton(api.parties.length == 1 ? 'توقيع المستند' : 'توقيع ${party.label}',
                icon: AppIcon.edit, kind: index == 0 ? ButtonKind.primary : ButtonKind.secondary, onPressed: () => _sign(context, ref, value, party)),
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

  Future<void> _sign(BuildContext context, WidgetRef ref, TransferDocument document, SigningParty party) async {
    final me = switch (ref.read(authControllerProvider)) { SignedIn(:final me) => me, _ => null };
    final signature = await askForSignature(context, name: party == SigningParty.driver ? '' : me?.fullName ?? '');
    if (signature == null || !context.mounted) return;
    final signed = await attempt(context, () async {
      final fileId = await ref.read(filesApiProvider).upload(signature.image, FileCategory.signature);
      await ref.read(documentsApiProvider).sign(document.id, party, signature.name, signatureFileId: fileId);
    });
    if (!signed) return;
    ref.read(dataVersionProvider.notifier).changed();
    if (context.mounted) showMessage(context, 'تم التوقيع على المستند');
  }
}
