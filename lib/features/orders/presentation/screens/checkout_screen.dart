import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/checkout_hero.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/price_line.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/step_indicator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../domain/order_parts.dart';
import '../checkout_draft.dart';
import '../checkout_view_model.dart';
import '../widgets/checkout_card.dart';
import '../widgets/checkout_payment_section.dart';
import '../widgets/checkout_review_sections.dart';

/// "Secure Checkout": review, then place and pay.
///
/// The totals shown are the server's quote, and that quote's figure is sent
/// back when placing - if the price moved the server answers PRICE_CHANGED,
/// the quote is refreshed and the customer confirms the new total. The app
/// never decides that payment succeeded.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _instructions = TextEditingController();

  @override
  void initState() {
    super.initState();
    _instructions.text = ref.read(checkoutDraftProvider).instructions ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) => _quote());
  }

  @override
  void dispose() {
    _instructions.dispose();
    super.dispose();
  }

  void _quote() {
    final details = ref.read(checkoutDraftProvider).toDetails();
    if (details != null) ref.read(checkoutViewModelProvider.notifier).requestQuote(details);
  }

  Future<void> _place() async {
    final checkout = ref.read(checkoutViewModelProvider.notifier);

    // Re-quote first, and wait for it: the note the customer just typed goes
    // out with the order, and the price is confirmed one last time before
    // anything is placed. Placing before the quote lands would be refused by
    // the view-model, which only places from a quoted state.
    ref.read(checkoutDraftProvider.notifier).setInstructions(_instructions.text);
    final details = ref.read(checkoutDraftProvider).toDetails();
    if (details == null) return;

    await checkout.requestQuote(details);
    if (!mounted || ref.read(checkoutViewModelProvider).step != CheckoutStep.quoted) return;

    await checkout.placeAndPay();
    if (!mounted) return;

    final state = ref.read(checkoutViewModelProvider);
    final order = state.order;
    if (order != null) {
      // The order exists from this point on, paid or not. Sending the
      // customer to its confirmation screen is right either way: that screen
      // shows the real payment state and how to finish paying.
      ref.read(checkoutDraftProvider.notifier).clear();
      context.go(Routes.orderPlacedOf(order.orderNumber));
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(checkoutDraftProvider);
    final checkout = ref.watch(checkoutViewModelProvider);

    if (!draft.isComplete) return const _IncompleteDraft();

    final isBusy = checkout.step == CheckoutStep.quoting ||
        checkout.step == CheckoutStep.placing ||
        checkout.step == CheckoutStep.awaitingPayment;

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'Secure checkout'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(15, 18, 15, 30),
        children: [
          const Breadcrumb(['Home', 'Cart', 'Address', 'Schedule', 'Checkout']),
          const SizedBox(height: 12),
          const CheckoutHero(
            kicker: 'Almost there',
            title: 'Secure Checkout',
            intro: 'Confirm your details, delivery schedule and payment method.',
          ),
          const StepIndicator(steps: StepIndicator.checkoutSteps, currentIndex: 2),
          if (NoticeStrip.forFailure(checkout.failure, onRetry: _quote) case final Widget notice)
            notice,
          CustomerInformationSection(address: draft.address!),
          DeliveryScheduleSection(
            draft: draft,
            instructions: _instructions,
          ),
          const CheckoutPaymentSection(),
          CheckoutCard(
            title: 'Order summary',
            child: _Summary(
              quote: checkout.quote,
              isBusy: isBusy,
              step: checkout.step,
              onRetry: _quote,
              onPlace: _place,
            ),
          ),
          const SizedBox(height: 17),
          Text(
            'Delivery charges are calculated from the serviceable delivery area. '
            'Your order is confirmed only after successful payment and PIN / slot '
            'validation.',
            style: AppText.micro.copyWith(fontSize: 9),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.quote,
    required this.isBusy,
    required this.step,
    required this.onRetry,
    required this.onPlace,
  });

  final OrderQuote? quote;
  final bool isBusy;
  final CheckoutStep step;
  final VoidCallback onRetry;
  final VoidCallback onPlace;

  @override
  Widget build(BuildContext context) {
    final quote = this.quote;
    if (quote == null) {
      return step == CheckoutStep.quoting
          ? const LoadingBlock(height: 140)
          : Column(
              children: [
                Text(
                  'We could not price this order. Please try again.',
                  style: AppText.caption,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppDimens.gapMd),
                SecondaryButton(
                  label: 'Get a price',
                  height: AppDimens.buttonHeightSm,
                  onPressed: onRetry,
                ),
              ],
            );
    }

    final totals = quote.totals;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in quote.lines) _QuoteLine(line: line),
        const SizedBox(height: AppDimens.gapSm),
        TotalRow(label: 'Subtotal', value: totals.subtotal.display),
        if (!totals.discount.isZero)
          TotalRow(
            label: 'Coupon discount',
            value: '− ${totals.discount.display}',
            isCredit: true,
          ),
        TotalRow(label: 'Delivery charges', value: totals.deliveryCharge.display),
        if (!totals.tax.isZero) TotalRow(label: 'Taxes', value: totals.tax.display),
        const Divider(height: 20),
        TotalRow(label: 'Total payable', value: totals.total.display, isEmphasised: true),
        const SizedBox(height: AppDimens.gapMd),
        PrimaryButton(
          label: 'Place order & pay ${totals.total.display}',
          height: 50,
          isBusy: isBusy,
          onPressed: step == CheckoutStep.quoted ? onPlace : null,
        ),
        const SizedBox(height: AppDimens.gapMd),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 11, color: AppColors.muted),
            const SizedBox(width: 5),
            Text(
              'Secure checkout · online prepaid payment',
              style: AppText.micro.copyWith(fontSize: 9),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuoteLine extends StatelessWidget {
  const _QuoteLine({required this.line});

  final OrderLine line;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppDimens.gapMd),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.productName,
                    style: AppText.caption.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (line.variantName case final String variant) variant,
                      'Qty ${line.quantity}',
                    ].join(' · '),
                    style: AppText.micro.copyWith(fontSize: 9),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppDimens.gapSm),
            Text(line.lineTotal.display, style: AppText.price.copyWith(fontSize: 12)),
          ],
        ),
      );
}

/// Reached only if checkout is opened without a chosen address or schedule
/// (a stale deep link, say) - it sends the customer back rather than quoting
/// an order that cannot exist.
class _IncompleteDraft extends StatelessWidget {
  const _IncompleteDraft();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const FlorexTitleBar(title: 'Secure checkout'),
        body: Padding(
          padding: const EdgeInsets.all(AppDimens.gutter),
          child: EmptyBlock(
            icon: Icons.assignment_outlined,
            title: 'Checkout is not ready',
            message: 'Choose a delivery address and a delivery slot first.',
            actionLabel: 'Choose address',
            onAction: () => context.go(Routes.checkoutAddress),
          ),
        ),
      );
}
