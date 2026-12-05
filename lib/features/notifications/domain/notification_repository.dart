import '../../../core/network/api_response.dart';
import 'app_notification.dart';

/// The in-app notification centre.
abstract interface class NotificationRepository {
  Future<Paged<AppNotification>> list({int page = 1});
  Future<int> unreadCount();
  Future<void> markRead(String id);
  Future<void> markAllRead();
  Future<void> delete(String id);
}

/// Promotional opt-outs. Order updates are always sent.
abstract interface class NotificationPreferencesRepository {
  Future<NotificationPreferences> get();
  Future<NotificationPreferences> update({bool? promotionalPush, bool? promotionalEmail});
}
