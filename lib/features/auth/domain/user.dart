import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/server_date.dart';

@immutable
class User {
  const User({required this.id, required this.email, this.name, this.phone, this.joinedOn});

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json.integer('id'),
    name: json.strOrNull('name'),
    email: json.str('email'),
    phone: json.strOrNull('phone'),
    joinedOn: ServerDate.maybe(json['joined_on'], json['joined_on_iso']),
  );

  final int id;
  final String? name;

  /// The account's identity. Always present, and not editable from the app -
  /// moving an account to another address needs a code sent to it.
  final String email;

  /// Optional: a number FLOREX can call about a delivery, not a credential.
  final String? phone;

  final ServerDate? joinedOn;

  /// What to greet them with when they have not given a name yet.
  String get displayName => switch (name?.trim()) {
    final String value when value.isNotEmpty => value,
    _ => email,
  };
}
