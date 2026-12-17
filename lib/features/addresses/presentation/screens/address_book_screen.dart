import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/address.dart';
import '../addresses_view_model.dart';
import '../widgets/address_card.dart';

/// "Saved Addresses": the account's address book, where an address can be
/// added, edited, made default or deleted.
class AddressBookScreen extends ConsumerStatefulWidget {
  const AddressBookScreen({super.key});

  @override
  ConsumerState<AddressBookScreen> createState() => _AddressBookScreenState();
}

class _AddressBookScreenState extends ConsumerState<AddressBookScreen> {
  Future<void> _delete(Address address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this address?'),
        content: Text(
          '${address.label ?? address.recipientName} will be removed from your '
          'address book. Orders already placed are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final failure = await ref.read(addressesViewModelProvider.notifier).delete(address.id);
    if (!mounted) return;
    reportMutation(context, failure, successMessage: 'Address deleted');
  }

  Future<void> _makeDefault(Address address) async {
    final failure = await ref.read(addressesViewModelProvider.notifier).makeDefault(address.id);
    if (!mounted) return;
    reportMutation(context, failure, successMessage: 'Default address updated');
  }

  @override
  Widget build(BuildContext context) {
    final addresses = ref.watch(addressesViewModelProvider);

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'Saved Addresses'),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(addressesViewModelProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.gutter,
            AppDimens.gapLg,
            AppDimens.gutter,
            AppDimens.gapXl,
          ),
          children: [
            const PageHeading(
              kicker: 'Delivery locations',
              title: 'Saved Addresses',
              intro: 'Where your flowers can be delivered. The default address '
                  'is offered first at checkout.',
            ),
            AsyncView<List<Address>>(
              value: addresses,
              onRetry: () => ref.invalidate(addressesViewModelProvider),
              builder: (context, list) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (list.isEmpty)
                    const EmptyBlock(
                      icon: Icons.location_on_outlined,
                      title: 'No addresses yet',
                      message: 'Add the address your flowers should be delivered to.',
                    )
                  else
                    for (final address in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AddressCard(
                          address: address,
                          onEdit: () => context.goTo(Routes.addressEdit(address.id)),
                          onDelete: () => _delete(address),
                          onMakeDefault: () => _makeDefault(address),
                        ),
                      ),
                  const SizedBox(height: AppDimens.gapMd),
                  PrimaryButton(
                    label: 'Add a new address',
                    icon: Icons.add,
                    onPressed: () => context.goTo(Routes.addressNew),
                  ),
                  const SizedBox(height: AppDimens.gapMd),
                  Text(
                    'FLOREX delivers to configured Nashik PIN codes. A PIN code is '
                    'checked for serviceability before an order is confirmed.',
                    style: AppText.micro,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
