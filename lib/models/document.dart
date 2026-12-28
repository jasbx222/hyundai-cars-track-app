import '../core/api/json.dart';
import 'enums.dart';

class DocumentSignature {
  const DocumentSignature(this.party, this.partyName, this.signerName, this.signedAt);

  factory DocumentSignature.fromJson(Json json) => DocumentSignature(json.enumeration('party', SigningParty.values, SigningParty.dealer),
      json.str('partyName'), json.str('signerName'), json.utc('signedAtUtc'));

  final SigningParty party;
  final String partyName;
  final String signerName;
  final DateTime signedAt;
}

class TransferDocument {
  const TransferDocument({required this.id, required this.number, required this.kind, required this.kindName, required this.issuedAt, required this.invoiceNumber, required this.signatures, this.buyerName});

  factory TransferDocument.fromJson(Json json) => TransferDocument(
        id: json.str('id'),
        number: json.str('number'),
        kind: json.enumeration('kind', TransferDocumentKind.values, TransferDocumentKind.transport),
        kindName: json.str('kindName'),
        issuedAt: json.utc('issuedAtUtc'),
        invoiceNumber: json.str('invoiceNumber'),
        buyerName: json.strOrNull('buyerName'),
        signatures: json.list('signatures', DocumentSignature.fromJson),
      );

  final String id;
  final String number;
  final TransferDocumentKind kind;
  final String kindName;
  final DateTime issuedAt;
  final String invoiceNumber;
  final String? buyerName;
  final List<DocumentSignature> signatures;

  bool signedBy(SigningParty party) => signatures.any((signature) => signature.party == party);
}
