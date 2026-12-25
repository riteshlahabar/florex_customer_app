import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../../auth/domain/price_access.dart';
import '../../../auth/presentation/session_view_model.dart';

/// What the cart shows whoever may not buy yet: a guest a way to sign in, a
/// customer FLOREX has not approved what the account is waiting for.
class CartGate extends ConsumerWidget {
  const CartGate({required this.access, super.key});

  final PriceAccess access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = access.status;
    return EmptyBlock(
      icon: Icons.shopping_bag_outlined,
      title: status?.title ?? 'Sign in to use your cart',
      message: status == null
          ? 'Sign in with your mobile number to see prices and order flowers.'
          : ref.watch(sessionViewModelProvider).value?.approvalMessage ??
              'Prices and ordering open once FLOREX approves your account.',
      actionLabel: access.actionLabel,
      onAction: () => context.openPriceAccess(access),
    );
  }
}
