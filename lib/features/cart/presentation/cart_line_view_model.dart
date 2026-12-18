import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import 'cart_view_model.dart';

/// Changing one cart line from the cart screen.
///
/// State: the id of the line being changed, or null when idle - its tile shows
/// a spinner and the other lines stay usable. The cart itself stays in
/// [CartViewModel]; this only tracks which line is travelling.
class CartLineEditViewModel extends Notifier<int?> {
  @override
  int? build() => null;

  Future<Failure?> setQuantity(int lineId, int quantity) =>
      _run(lineId, () => ref.read(cartViewModelProvider.notifier).setQuantity(lineId, quantity));

  Future<Failure?> remove(int lineId) => _run(lineId, () => ref.read(cartViewModelProvider.notifier).remove(lineId));

  Future<Failure?> _run(int lineId, Future<Failure?> Function() action) async {
    state = lineId;
    final failure = await action();
    if (ref.mounted) state = null;
    return failure;
  }
}

final cartLineEditViewModelProvider =
    NotifierProvider.autoDispose<CartLineEditViewModel, int?>(CartLineEditViewModel.new);
