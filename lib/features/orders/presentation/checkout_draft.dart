import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../addresses/domain/address.dart';
import '../../auth/presentation/session_view_model.dart';
import '../../delivery/domain/delivery_models.dart';
import '../domain/checkout_details.dart';

/// What the customer has chosen so far on the way through checkout.
///
/// Checkout is three screens - address, schedule, payment - so the choices
/// live here rather than in any one of them. [toDetails] is what the payment
/// screen quotes and places with; it is null until every required choice has
/// been made, which is what keeps the continue buttons honest.
@immutable
class CheckoutDraft {
  const CheckoutDraft({this.address, this.date, this.slot, this.instructions, this.couponCode});

  final Address? address;
  final DeliveryDate? date;
  final DeliverySlot? slot;
  final String? instructions;

  /// The coupon already applied to the cart, carried into the quote.
  final String? couponCode;

  bool get hasAddress => address != null;
  bool get hasSchedule => date != null && slot != null;
  bool get isComplete => hasAddress && hasSchedule;

  CheckoutDetails? toDetails() {
    final address = this.address;
    final date = this.date;
    final slot = this.slot;
    if (address == null || date == null || slot == null) return null;

    return CheckoutDetails(
      pincode: address.pincode,
      deliveryDate: date.display,
      slotId: slot.id,
      recipientName: address.recipientName,
      recipientPhone: address.recipientPhone,
      area: address.area,
      fullAddress: address.fullAddress,
      city: address.city,
      landmark: address.landmark,
      district: address.district,
      state: address.state,
      specialInstructions: instructions,
      couponCode: couponCode,
    );
  }
}

class CheckoutDraftNotifier extends Notifier<CheckoutDraft> {
  int? _customerId;

  /// Kept until another customer signs in or this one signs out: one
  /// customer's address and coupon never reach the next one's checkout.
  @override
  CheckoutDraft build() {
    final previousId = _customerId;
    _customerId = ref.watch(sessionKeyProvider);
    final isSameCustomer = previousId == null || previousId == _customerId;
    return (isSameCustomer ? stateOrNull : null) ?? const CheckoutDraft();
  }

  void setAddress(Address address) => state = CheckoutDraft(
        address: address,
        // A new address can mean a new PIN, so a slot chosen for the old one
        // is dropped rather than carried into a quote the server will refuse.
        instructions: state.instructions,
        couponCode: state.couponCode,
      );

  /// Choosing a date clears any slot: capacity is held per date, so a slot
  /// picked for another date cannot be assumed to still exist.
  void setDate(DeliveryDate date) => state = CheckoutDraft(
        address: state.address,
        date: date,
        instructions: state.instructions,
        couponCode: state.couponCode,
      );

  void setSchedule({required DeliveryDate date, required DeliverySlot slot}) => state = CheckoutDraft(
        address: state.address,
        date: date,
        slot: slot,
        instructions: state.instructions,
        couponCode: state.couponCode,
      );

  void setInstructions(String? instructions) => state = CheckoutDraft(
        address: state.address,
        date: state.date,
        slot: state.slot,
        instructions: instructions == null || instructions.trim().isEmpty ? null : instructions.trim(),
        couponCode: state.couponCode,
      );

  void setCouponCode(String? code) => state = CheckoutDraft(
        address: state.address,
        date: state.date,
        slot: state.slot,
        instructions: state.instructions,
        couponCode: code,
      );

  /// After a placed order, so the next checkout starts clean.
  void clear() => state = const CheckoutDraft();
}

final checkoutDraftProvider =
    NotifierProvider<CheckoutDraftNotifier, CheckoutDraft>(CheckoutDraftNotifier.new);
