import '../../../core/network/api_client.dart';
import '../../../core/network/api_response.dart';
import '../domain/app_notification.dart';
import '../domain/notification_repository.dart';
import '../domain/push.dart';

class NotificationRepositoryImpl implements NotificationRepository, NotificationPreferencesRepository, DeviceRegistrar {
  NotificationRepositoryImpl(this._api, {required this.platform, required this.appVersion});

  final ApiClient _api;
  final String platform;
  final String appVersion;

  @override
  Future<Paged<AppNotification>> list({int page = 1}) async {
    final response = await _api.get('/notifications', query: {'page': page});
    return Paged(
      items: response.objects.map(AppNotification.fromJson).toList(growable: false),
      meta: PageMeta.fromMeta(response.meta),
    );
  }

  @override
  Future<int> unreadCount() async => ((await _api.get('/notifications/unread-count')).object['unread_count'] as num?)?.toInt() ?? 0;

  @override
  Future<void> markRead(String id) => _api.post('/notifications/${Uri.encodeComponent(id)}/read');

  @override
  Future<void> markAllRead() => _api.post('/notifications/read-all');

  @override
  Future<void> delete(String id) => _api.delete('/notifications/${Uri.encodeComponent(id)}');

  @override
  Future<NotificationPreferences> get() async =>
      NotificationPreferences.fromJson((await _api.get('/notifications/preferences')).object);

  @override
  Future<NotificationPreferences> update({bool? promotionalPush, bool? promotionalEmail}) async =>
      NotificationPreferences.fromJson((await _api.patch('/notifications/preferences', body: {
        'promotional_push': ?promotionalPush,
        'promotional_email': ?promotionalEmail,
      }))
          .object);

  @override
  Future<void> register(String token) =>
      _api.post('/devices', body: {'token': token, 'platform': platform, 'app_version': appVersion});

  @override
  Future<void> unregister(String token) => _api.delete('/devices/${Uri.encodeComponent(token)}');
}
