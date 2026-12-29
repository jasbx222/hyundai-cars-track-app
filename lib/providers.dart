import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/api/api_client.dart';
import 'core/auth/session_store.dart';
import 'core/config.dart';
import 'core/device/id_card/id_card_reader.dart';
import 'core/device/id_card/nfc_id_card_reader.dart';
import 'core/device/push/firebase_push.dart';
import 'core/device/push/push_service.dart';
import 'core/files/files_api.dart';
import 'features/auth/auth_api.dart';
import 'features/auth/auth_controller.dart';
import 'features/dealer/dealer_api.dart';
import 'features/documents/documents_api.dart';
import 'features/notifications/notifications_api.dart';
import 'features/places/places_api.dart';
import 'features/warehouse/warehouse_api.dart';
import 'models/session.dart';

/// Where the parts of the app are put together. Tests replace what they need here.
final sessionStoreProvider = Provider<SessionStore>((ref) => const SecureSessionStore());
final apiClientProvider = Provider((ref) => ApiClient(Dio(BaseOptions(baseUrl: AppConfig.apiUrl)), ref.watch(sessionStoreProvider)));

final idCardReaderProvider = Provider<IdCardReader>((ref) => NfcIdCardReader());
final pushServiceProvider = Provider<PushService>((ref) => PushConfig.isSet ? FirebasePush() : const NoPush());

final authApiProvider = Provider((ref) => AuthApi(ref.watch(apiClientProvider)));
final filesApiProvider = Provider((ref) => FilesApi(ref.watch(apiClientProvider)));
final dealerApiProvider = Provider((ref) => DealerApi(ref.watch(apiClientProvider)));
final warehouseApiProvider = Provider((ref) => WarehouseApi(ref.watch(apiClientProvider)));
final placesApiProvider = Provider((ref) => PlacesApi(ref.watch(apiClientProvider)));
final documentsApiProvider = Provider((ref) => DocumentsApi(
    ref.watch(apiClientProvider), switch (ref.watch(authControllerProvider)) { SignedIn(:final me) => me.accountType, _ => null } ?? AccountType.dealer));
final notificationsApiProvider = Provider((ref) => NotificationsApi(ref.watch(apiClientProvider)));

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);
