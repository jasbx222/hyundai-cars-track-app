import '../../core/api/api_client.dart';
import '../../core/api/json.dart';
import '../../core/api/paged.dart';
import '../../models/dealer.dart';

/// Used by both account types.
class NotificationsApi {
  const NotificationsApi(this._client);

  final ApiClient _client;

  Future<Paged<AppNotification>> list({int page = 1, bool unreadOnly = false}) =>
      _client.getPage('notifications', AppNotification.fromJson, page: page, query: {'unreadOnly': unreadOnly ? true : null});
  Future<int> unreadCount() async => (await _client.get('notifications/unread-count')).integer('total');
  Future<void> markRead(String id) => _client.post('notifications/$id/read');
  Future<void> markAllRead() => _client.post('notifications/read-all');
}
