import 'package:flutter_riverpod/flutter_riverpod.dart';

extension CurrentAsyncValue<T> on AsyncValue<T> {
  /// The value, unless it may be left over from before a dependency changed.
  ///
  /// While a provider reloads, and after a reload fails, Riverpod keeps the
  /// previous value in `value`. For customer data the change is usually the
  /// session, so that leftover may be the previous customer's: derived state
  /// (default address, saved hearts, unread badge) reads this instead.
  T? get currentValue => isReloading || hasError ? null : value;
}
