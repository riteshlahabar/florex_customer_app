import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/server_date.dart';
import 'approval_status.dart';
import 'business_details.dart';

@immutable
class User {
  const User({
    required this.id,
    required this.email,
    required this.approvalStatus,
    this.name,
    this.phone,
    this.customerType,
    this.businessName,
    this.gstin,
    this.approvalMessage,
    this.approvalNote,
    this.joinedOn,
    this.avatarUrl,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json.integer('id'),
    name: json.strOrNull('name'),
    email: json.str('email'),
    phone: json.strOrNull('phone'),
    customerType: CustomerType.maybe(json.strOrNull('customer_type')),
    businessName: json.strOrNull('business_name'),
    gstin: json.strOrNull('gstin'),
    approvalStatus: ApprovalStatus.fromApi(json.strOrNull('approval_status')),
    approvalMessage: json.strOrNull('approval_message'),
    approvalNote: json.strOrNull('approval_note'),
    joinedOn: ServerDate.maybe(json['joined_on'], json['joined_on_iso']),
    avatarUrl: json.strOrNull('avatar_url'),
  );

  final int id;
  final String? name;

  /// How FLOREX writes to them. A contact, not the identity.
  final String email;

  /// The account's identity, 10 digits. Not editable from the app: moving an
  /// account to another number needs a code sent to it.
  final String? phone;

  final CustomerType? customerType;
  final String? businessName;
  final String? gstin;

  final ApprovalStatus approvalStatus;

  /// What the server tells the customer about [approvalStatus].
  final String? approvalMessage;

  /// What FLOREX staff wrote: the information asked for, or the reason.
  final String? approvalNote;

  final ServerDate? joinedOn;

  /// The profile photo, an absolute URL; null when none is set.
  final String? avatarUrl;

  /// The business details may be changed only while FLOREX asks for them.
  bool get canEditBusinessDetails => approvalStatus == ApprovalStatus.infoRequested;

  /// What to greet them with when they have not given a name yet.
  String get displayName => switch (name?.trim()) {
    final String value when value.isNotEmpty => value,
    _ => email,
  };
}
