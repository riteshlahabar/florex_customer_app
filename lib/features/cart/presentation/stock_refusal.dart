import '../../../core/error/error_code.dart';
import '../../../core/error/failure.dart';
import '../domain/cart.dart';

/// What the cart says when the server refuses a quantity for lack of stock.
///
/// The server's own sentence ends "Please reduce the quantity", which reads
/// wrongly on a line already at 1 or on an item that has none left. The cart
/// knows the line, so it says what is actually true and what to do next.
sealed class StockRefusal {
  const StockRefusal(this.message);

  final String message;

  /// The refusal for [failure] on [line], or null when it is not a stock one.
  static StockRefusal? of(Failure? failure, CartLine line) {
    if (failure is! BusinessRuleFailure || failure.code != ErrorCode.outOfStock) return null;
    final name = line.productName ?? 'This flower';
    final available = failure.available ?? 0;

    if (available <= 0) return SoldOut('$name is out of stock. Remove it from your cart to continue.');
    if (available >= line.quantity) {
      return OnlyFewLeft('Only $available of $name left, and your cart already has the most we can deliver.');
    }
    return OnlyFewLeft('Only $available of $name left. Lower the quantity to $available to continue.');
  }
}

/// None left at all: the line can only be removed.
final class SoldOut extends StockRefusal {
  const SoldOut(super.message);
}

/// Some left, fewer than asked for.
final class OnlyFewLeft extends StockRefusal {
  const OnlyFewLeft(super.message);
}
