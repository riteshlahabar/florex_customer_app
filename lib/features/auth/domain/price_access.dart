import 'package:flutter/foundation.dart';

import 'approval_status.dart';
import 'user.dart';

/// Whether whoever is using the app may see prices and buy, and what to say
/// when they may not. The app's one definition, as `PriceAccess` is on the
/// server - which is what really decides: it sends no price to anyone else.
@immutable
class PriceAccess {
  /// The saved session is still being read.
  const PriceAccess.checking() : isChecking = true, customerId = null, status = null;

  const PriceAccess.guest() : isChecking = false, customerId = null, status = null;

  PriceAccess.of(User user) : isChecking = false, customerId = user.id, status = user.approvalStatus;

  final bool isChecking;

  /// Null for a guest.
  final int? customerId;
  final ApprovalStatus? status;

  bool get isOpen => status == ApprovalStatus.approved;
  bool get isGuest => !isChecking && status == null;

  /// What stands where a price would be.
  String get priceLabel => status?.priceLabel ?? 'Sign in to see prices';

  /// The label of the button that replaces buying.
  String get actionLabel => status == null ? 'Sign in' : 'View status';

  @override
  bool operator ==(Object other) =>
      other is PriceAccess &&
      other.isChecking == isChecking &&
      other.customerId == customerId &&
      other.status == status;

  @override
  int get hashCode => Object.hash(isChecking, customerId, status);
}
