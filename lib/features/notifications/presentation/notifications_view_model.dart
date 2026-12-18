import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/network/api_response.dart';
import '../../../core/presentation/mutation.dart';
import '../../../core/presentation/paged_notifier.dart';
import '../../auth/presentation/session_view_model.dart';
import '../domain/app_notification.dart';
import '../domain/notification_repository.dart';
import 'notification_providers.dart';

/// The notification centre list.
class NotificationsViewModel extends PagedNotifier<AppNotification> {
  NotificationRepository get _repo => ref.read(notificationRepositoryProvider);

  @override
  Future<PagedState<AppNotification>> build() {
    ref.watch(sessionKeyProvider);
    return super.build();
  }

  @override
  Future<Paged<AppNotification>> fetchPage(int page) => ref.watch(notificationRepositoryProvider).list(page: page);

  Future<Failure?> markRead(String id) async {
    final failure = await runMutation(() => _repo.markRead(id));
    if (failure == null) {
      replaceWhere((n) => n.id == id, (n) => n.markedRead());
      ref.invalidate(unreadCountProvider);
    }
    return failure;
  }

  Future<Failure?> markAllRead() async {
    final failure = await runMutation(_repo.markAllRead);
    if (failure == null) {
      replaceWhere((_) => true, (n) => n.markedRead());
      ref.invalidate(unreadCountProvider);
    }
    return failure;
  }

  Future<Failure?> delete(String id) async {
    final failure = await runMutation(() => _repo.delete(id));
    if (failure == null) {
      removeWhere((n) => n.id == id);
      ref.invalidate(unreadCountProvider);
    }
    return failure;
  }
}

final notificationsViewModelProvider =
    AsyncNotifierProvider.autoDispose<NotificationsViewModel, PagedState<AppNotification>>(NotificationsViewModel.new);

/// The bell badge.
final unreadCountProvider = FutureProvider.autoDispose<int>((ref) {
  ref.watch(sessionKeyProvider);
  return ref.watch(notificationRepositoryProvider).unreadCount();
});

/// Promotional opt-outs.
class NotificationPreferencesViewModel extends AsyncNotifier<NotificationPreferences> {
  @override
  Future<NotificationPreferences> build() {
    ref.watch(sessionKeyProvider);
    return ref.watch(notificationPreferencesRepositoryProvider).get();
  }

  Future<Failure?> save({bool? promotionalPush, bool? promotionalEmail}) => runMutation(() async {
        final updated = await ref
            .read(notificationPreferencesRepositoryProvider)
            .update(promotionalPush: promotionalPush, promotionalEmail: promotionalEmail);
        if (ref.mounted) state = AsyncData(updated);
      });
}

final notificationPreferencesViewModelProvider =
    AsyncNotifierProvider.autoDispose<NotificationPreferencesViewModel, NotificationPreferences>(
  NotificationPreferencesViewModel.new,
);
