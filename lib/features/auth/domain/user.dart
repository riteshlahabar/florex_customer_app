import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/server_date.dart';

@immutable
class User {
  const User({required this.id, required this.phone, this.name, this.email, this.joinedOn});

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json.integer('id'),
        name: json.strOrNull('name'),
        phone: json.str('phone'),
        email: json.strOrNull('email'),
        joinedOn: ServerDate.maybe(json['joined_on'], json['joined_on_iso']),
      );

  final int id;
  final String? name;
  final String phone;
  final String? email;
  final ServerDate? joinedOn;
}
