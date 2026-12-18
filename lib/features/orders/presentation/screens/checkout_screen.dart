import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/checkout_flow_step.dart';
import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/checkout_hero.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/step_indicator.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../checkout_draft.dart';
import '../checkout_view_model.dart';
import '../widgets/checkout_card.dart';
import '../widgets/checkout_payment_section.dart';
import '../widgets/checkout_review_sections.dart';
import '../widgets/checkout_summary.dart';

/// "Secure Checkout": review, choose how to pay, then place the order.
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
    if (!mounted) return;
    // A failure here means the payment method chosen is no longer offered: the
    // customer looks at what is left before anything is placed.
    final quoted = ref.read(checkoutViewModelProvider);
    if (quoted.step != CheckoutStep.quoted || quoted.failure != null) return;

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
      appBar: FlorexTitleBar(title: 'Secure checkout', subtitle: CheckoutFlowStep.payment.position),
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
          StepIndicator.checkout(CheckoutFlowStep.payment),
          CustomerInformationSection(address: draft.address!),
          DeliveryScheduleSection(
            draft: draft,
            instructions: _instructions,
          ),
          const CheckoutPaymentSection(),
          CheckoutCard(
            title: 'Order summary',
            child: CheckoutSummary(
              quote: checkout.quote,
              isBusy: isBusy,
              step: checkout.step,
              paymentMethod: checkout.paymentMethod,
              onRetry: _quote,
              onPlace: _place,
              // Next to the button, so a failed order is seen where it was tapped.
              failureNotice: NoticeStrip.forFailure(checkout.failure, onRetry: _quote),
            ),
          ),
          const SizedBox(height: 17),
          Text(
            'Delivery charges are calculated from the serviceable delivery area. '
            'Your PIN code and slot are checked again when you place the order, and '
            'an order is only final once it is confirmed.',
            style: AppText.micro,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Reached only if checkout is opened without a chosen address or schedule
/// (a stale deep link, say) - it sends the customer back rather than quoting
/// an order that cannot exist.
class _IncompleteDraft extends StatelessWidget {
  const _IncompleteDraft();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: FlorexTitleBar(title: 'Secure checkout', subtitle: CheckoutFlowStep.payment.position),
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
