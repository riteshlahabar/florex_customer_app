import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/checkout_flow_step.dart';
import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/checkout_hero.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/step_indicator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../orders/presentation/checkout_draft.dart';
import '../../domain/address.dart';
import '../addresses_view_model.dart';
import '../widgets/address_card.dart';

/// Checkout step 2: which saved address the flowers go to.
///
/// The default address is pre-selected so the common case is one tap. The
/// server validates the PIN again before the order is confirmed.
class AddressSelectionScreen extends ConsumerWidget {
  const AddressSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressesViewModelProvider);
    final draft = ref.watch(checkoutDraftProvider);

    return Scaffold(
      appBar: FlorexTitleBar(title: 'Delivery address', subtitle: CheckoutFlowStep.address.position),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 17, 16, 30),
        children: [
          const Breadcrumb(['Home', 'Cart', 'Delivery address']),
          const SizedBox(height: 15),
          const CheckoutHero(
            kicker: 'Delivery details',
            title: 'Select Delivery Address',
            intro: 'Choose where you would like your flowers delivered. '
                'You can also add a new address.',
          ),
          StepIndicator.checkout(CheckoutFlowStep.address),
          AsyncView<List<Address>>(
            value: addresses,
            onRetry: () => ref.invalidate(addressesViewModelProvider),
            builder: (context, list) => _Body(addresses: list, selectedId: draft.address?.id),
          ),
        ],
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.addresses, required this.selectedId});

  final List<Address> addresses;
  final int? selectedId;

  /// The chosen address, or the default one when nothing is chosen yet.
  Address? get _effective {
    if (selectedId case final int id) {
      final match = addresses.where((a) => a.id == id).firstOrNull;
      if (match != null) return match;
    }
    return addresses.where((a) => a.isDefault).firstOrNull ?? addresses.firstOrNull;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = _effective;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (addresses.isEmpty)
          const EmptyBlock(
            icon: Icons.location_on_outlined,
            title: 'No saved addresses',
            message: 'Add the address your flowers should be delivered to.',
          )
        else ...[
          SectionHeading(
            title: 'Your saved addresses',
            style: AppText.h4,
            trailingLabel: 'SELECT ONE',
          ),
          const SizedBox(height: AppDimens.gapMd),
          for (final address in addresses)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AddressCard(
                address: address,
                isSelected: address.id == selected?.id,
                onSelect: () => ref.read(checkoutDraftProvider.notifier).setAddress(address),
                onEdit: () => context.goTo(Routes.checkoutAddressEdit(address.id)),
              ),
            ),
        ],
        const SizedBox(height: 5),
        _AddButton(onTap: () => context.goTo(Routes.checkoutAddressNew)),
        const SizedBox(height: 16),
        TintedPanel(
          color: const Color(0xFFFAF6F8),
          borderColor: const Color(0xFFF0E4EA),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Delivery availability',
                style: AppText.micro.copyWith(color: AppColors.plum, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'FLOREX delivers to configured Nashik PIN codes. The address and '
                'PIN code are validated before your order is confirmed, and '
                'delivery is always scheduled for a future date.',
                style: AppText.micro,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimens.gapLg),
        PrimaryButton(
          label: 'Continue to delivery schedule',
          height: 46,
          onPressed: selected == null
              ? null
              : () {
                  ref.read(checkoutDraftProvider.notifier).setAddress(selected);
                  context.goTo(Routes.checkoutSchedule);
                },
        ),
        if (addresses.isNotEmpty && selected == null)
          Padding(
            padding: const EdgeInsets.only(top: AppDimens.gapSm),
            child: Text(
              'Please select a delivery address.',
              style: AppText.micro.copyWith(color: AppColors.danger),
              textAlign: TextAlign.center,
            ),
          ),
        TextButton(
          // Checkout is pushed over the cart, so this is a step back.
          onPressed: () => context.canPop() ? context.pop() : context.go(Routes.cart),
          child: Text(
            '← BACK TO CART',
            style: AppText.micro.copyWith(color: AppColors.plum, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: DottedOutline(
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add, size: 14, color: AppColors.plum),
                const SizedBox(width: AppDimens.gapSm),
                Text(
                  'ADD A NEW ADDRESS',
                  style: AppText.micro.copyWith(
                    color: AppColors.plum,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

/// The dashed "add" affordance the design uses for an empty slot.
class DottedOutline extends StatelessWidget {
  const DottedOutline({required this.child, this.height = 48, super.key});

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8FB),
          border: Border.all(color: const Color(0xFFC99AB2)),
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        ),
        child: child,
      );
}
