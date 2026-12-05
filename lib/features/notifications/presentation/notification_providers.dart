import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../data/notification_repository_impl.dart';
import '../domain/notification_repository.dart';
import '../domain/push.dart';

final _notificationRepositoryImplProvider = Provider<NotificationRepositoryImpl>((ref) {
  final config = ref.watch(appConfigProvider);
  return NotificationRepositoryImpl(ref.watch(apiClientProvider), platform: config.platform, appVersion: config.appVersion);
});

final notificationRepositoryProvider =
    Provider<NotificationRepository>((ref) => ref.watch(_notificationRepositoryImplProvider));

final notificationPreferencesRepositoryProvider =
    Provider<NotificationPreferencesRepository>((ref) => ref.watch(_notificationRepositoryImplProvider));

final deviceRegistrarProvider = Provider<DeviceRegistrar>((ref) => ref.watch(_notificationRepositoryImplProvider));

/// Replaced by the FCM implementation once Firebase is configured.
final pushTokenProvider = Provider<PushTokenProvider>((ref) => const NoPushTokenProvider());
