import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/checkout_flow_step.dart';
import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/checkout_hero.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/section_heading.dart';

import '../../../../core/presentation/widgets/step_indicator.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/presentation/widgets/tool_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/cart.dart';
import '../cart_line_view_model.dart';
import '../cart_view_model.dart';
import '../stock_refusal.dart';
import '../widgets/cart_line_tile.dart';
import '../widgets/cart_summary.dart';
import '../widgets/coupon_row.dart';

/// The cart: the lines, the summary and the way into checkout.
///
/// Totals are a preview the server produced; the real bill is quoted again at
/// placement. An unavailable line blocks checkout rather than failing later.
class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  Future<void> _setQuantity(BuildContext context, WidgetRef ref, int lineId, int quantity) async {
    final line = ref.read(cartViewModelProvider).value?.lines.where((l) => l.id == lineId).firstOrNull;
    final failure = await ref.read(cartLineEditViewModelProvider.notifier).setQuantity(lineId, quantity);
    if (!context.mounted || failure == null) return;

    switch (line == null ? null : StockRefusal.of(failure, line)) {
      case SoldOut(:final message):
        showFailureToast(
          context,
          failure,
          message: message,
          action: SnackBarAction(label: 'REMOVE', onPressed: () => _remove(context, ref, lineId)),
        );
      case OnlyFewLeft(:final message):
        showFailureToast(context, failure, message: message);
      case null:
        showFailureToast(context, failure);
    }
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, int lineId) async {
    final failure = await ref.read(cartLineEditViewModelProvider.notifier).remove(lineId);
    if (context.mounted) reportMutation(context, failure, successMessage: 'Removed from cart');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartViewModelProvider);
    final busyLineId = ref.watch(cartLineEditViewModelProvider);

    return Scaffold(
      appBar: FlorexAppBar(
        onLogoTap: () => context.go(Routes.home),
        actions: [
          ToolButton(
            icon: Icons.favorite_border,
            tooltip: 'Wishlist',
            onPressed: () => context.goTo(Routes.wishlist),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(cartViewModelProvider),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 17, 16, 30),
          children: [
            const Breadcrumb(['Home', 'Shopping cart']),
            const SizedBox(height: 15),
            const CheckoutHero(
              kicker: 'Your flower selection',
              title: 'Shopping Cart',
              titleSize: 28,
              intro: 'Review your selected flowers before continuing to scheduled delivery.',
            ),
            StepIndicator.checkout(CheckoutFlowStep.cart),
            AsyncView<Cart>(
              value: cart,
              onRetry: () => ref.invalidate(cartViewModelProvider),
              builder: (context, data) => data.isEmpty
                  ? const _EmptyCart()
                  : _CartBody(
                      cart: data,
                      busyLineId: busyLineId,
                      onQuantityChanged: (lineId, quantity) => _setQuantity(context, ref, lineId, quantity),
                      onRemove: (lineId) => _remove(context, ref, lineId),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartBody extends StatelessWidget {
  const _CartBody({
    required this.cart,
    required this.busyLineId,
    required this.onQuantityChanged,
    required this.onRemove,
  });

  final Cart cart;
  final int? busyLineId;
  final void Function(int lineId, int quantity) onQuantityChanged;
  final void Function(int lineId) onRemove;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Items in your cart', style: AppText.h4)),
              Text(
                '${cart.totals.itemCount} ${cart.totals.itemCount == 1 ? 'item' : 'items'}',
                style: AppText.micro,
              ),
            ],
          ),
          const SizedBox(height: 11),
          if (cart.hasOutOfStockItems && !cart.hasUnavailableItems)
            const NoticeStrip(
              message: 'Some flowers in your cart are out of stock. '
                  'Remove them to continue to checkout.',
            ),
          if (cart.hasUnavailableItems)
            const NoticeStrip(
              message: 'Some flowers in your cart are no longer available. '
                  'Remove them to continue to checkout.',
            ),
          for (final line in cart.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: CartLineTile(
                line: line,
                isBusy: busyLineId == line.id,
                onQuantityChanged: (quantity) => onQuantityChanged(line.id, quantity),
                onRemove: () => onRemove(line.id),
              ),
            ),
          TextButton(
            onPressed: () => context.go(Routes.shop),
            child: Text(
              '← CONTINUE SHOPPING',
              style: AppText.micro.copyWith(
                color: AppColors.plum,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: AppDimens.gapSm),
          CartSummary(
            cart: cart,
            footer: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CouponRow(appliedCode: cart.couponCode),
                const SizedBox(height: 13),
                PrimaryButton(
                  label: 'Proceed to checkout',
                  height: 45,
                  onPressed: cart.canCheckout
                      ? () => context.goTo(Routes.checkoutAddress)
                      : null,
                ),
                const SizedBox(height: 11),
                Text(
                  'Choose your preferred future delivery date at checkout. '
                  'Delivery is limited to configured Nashik PIN codes.',
                  style: AppText.micro,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      );
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EmptyBlock(
            icon: Icons.shopping_bag_outlined,
            title: 'Your cart is waiting for flowers',
            message: 'Browse the FLOREX collection and add your favourite '
                'flowers to get started.',
            actionLabel: 'Explore flowers',
            onAction: () => context.go(Routes.shop),
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(
                child: _Assurance(
                  icon: Icons.local_florist_outlined,
                  title: 'Fresh flower selection',
                  message: 'Explore bouquets, roses, lilies and more.',
                ),
              ),
              SizedBox(width: 9),
              Expanded(
                child: _Assurance(
                  icon: Icons.schedule_outlined,
                  title: 'Advance pre-booking',
                  message: 'Schedule a preferred future delivery date.',
                ),
              ),
            ],
          ),
        ],
      );
}

class _Assurance extends StatelessWidget {
  const _Assurance({required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF6F8),
          border: Border.all(color: const Color(0xFFF0E4EA)),
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 12, color: AppColors.plum),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    title,
                    style: AppText.micro.copyWith(
                      color: AppColors.plum,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(message, style: AppText.micro),
          ],
        ),
      );
}
