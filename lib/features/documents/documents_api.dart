import 'dart:typed_data';

import '../../core/api/api_client.dart';
import '../../core/api/json.dart';
import '../../models/document.dart';
import '../../models/enums.dart';
import '../../models/session.dart';

/// Transfer documents. Each account type reads them at its own address, and may sign for its own parties only.
class DocumentsApi {
  DocumentsApi(this._client, AccountType type)
      : _root = type == AccountType.dealer ? 'dealer/documents' : 'documents',
        parties = type == AccountType.dealer ? const [SigningParty.dealer] : const [SigningParty.warehouse, SigningParty.driver];

  final ApiClient _client;
  final String _root;

  /// Who can sign on this phone.
  final List<SigningParty> parties;

  Future<TransferDocument> read(String id) async => TransferDocument.fromJson(await _client.get('$_root/$id'));
  Future<Uint8List> pdf(String id) async => Uint8List.fromList(await _client.download('$_root/$id', {'format': 'pdf'}));
  Future<void> sign(String id, SigningParty party, String signerName, {String? signatureFileId}) =>
      _client.post('$_root/$id/signatures', {'party': party.apiName, 'signerName': signerName, 'signatureFileId': signatureFileId});
}
