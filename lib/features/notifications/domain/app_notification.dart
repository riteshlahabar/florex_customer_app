import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/server_date.dart';

@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.event,
    required this.title,
    required this.body,
    required this.action,
    required this.isRead,
    this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json.str('id'),
        event: json.strOrNull('event') ?? '',
        title: json.strOrNull('title') ?? '',
        body: json.strOrNull('body') ?? '',
        action: json.objOrNull('action') ?? const {},
        isRead: json.flag('is_read'),
        createdAt: ServerDate.maybe(json['created_at'], json['created_at_iso']),
      );

  final String id;
  final String event;
  final String title;
  final String body;

  /// Deep-link target, e.g. `{ "type": "order", "order_number": "FX10248" }`.
  /// Treat as untrusted input when routing.
  final Map<String, dynamic> action;
  final bool isRead;
  final ServerDate? createdAt;

  AppNotification markedRead() =>
      AppNotification(id: id, event: event, title: title, body: body, action: action, isRead: true, createdAt: createdAt);
}

@immutable
class NotificationPreferences {
  const NotificationPreferences({required this.promotionalPush, required this.promotionalEmail});

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) => NotificationPreferences(
        promotionalPush: json['promotional_push'] != false,
        promotionalEmail: json['promotional_email'] != false,
      );

  final bool promotionalPush;
  final bool promotionalEmail;
}
