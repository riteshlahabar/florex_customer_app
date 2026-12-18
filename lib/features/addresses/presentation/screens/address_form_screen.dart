import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/async_value_x.dart';
import '../../../../core/presentation/widgets/checkout_hero.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/section_heading.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/address.dart';
import '../address_form_view_model.dart';
import '../addresses_view_model.dart';
import '../widgets/default_address_toggle.dart';
import '../widgets/standard_address_fields.dart';

/// Add or edit a delivery address.
///
/// Required fields carry a red asterisk, each one fails with its own message,
/// and a rejected submit scrolls to the first invalid field. Per-field errors
/// the server returns are shown on the field they belong to.
class AddressFormScreen extends ConsumerStatefulWidget {
  const AddressFormScreen({this.addressId, super.key});

  /// Null to add, an id to edit.
  final int? addressId;

  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends ConsumerState<AddressFormScreen> {
  final _form = GlobalKey<FlorexFormState>();
  final _label = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _place = StandardAddressControllers();

  // Purely visual form state; the save's busy flag and failure live in
  // [AddressFormViewModel].
  bool _isDefault = false;
  bool _isPrefilled = false;

  bool get _isEditing => widget.addressId != null;

  @override
  void dispose() {
    for (final controller in [_label, _name, _phone]) {
      controller.dispose();
    }
    _place.dispose();
    super.dispose();
  }

  void _prefill(Address address) {
    if (_isPrefilled) return;
    _isPrefilled = true;
    _label.text = address.label ?? '';
    _name.text = address.recipientName;
    _phone.text = address.recipientPhone;
    _place.prefill(address);
    _isDefault = address.isDefault;
    if (_place.needsPlace) _fillPlace(address.pincode);
  }

  /// The PIN is the last address field, so the district and state it implies
  /// are only written where the customer left them blank.
  Future<void> _fillPlace(String pincode) async {
    final place = await ref.read(addressesViewModelProvider.notifier).placeOf(pincode);
    if (!mounted || place == null || _place.pincode.text != pincode) return;
    _place.fillPlace(districtName: place.district, stateName: place.state);
  }

  Future<void> _save() async {
    final viewModel = ref.read(addressFormViewModelProvider.notifier);
    if (ref.read(addressFormViewModelProvider).failure != null) {
      viewModel.clearFailure();
      // The fields must let go of the server's last messages before they validate.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    if (!_form.currentState!.validateAndReveal()) return;

    final input = AddressInput(
      label: _label.text.trim().isEmpty ? null : _label.text.trim(),
      recipientName: _name.text,
      recipientPhone: _phone.text,
      fullAddress: _place.address.text,
      area: _place.area.text,
      city: _place.city.text,
      landmark: _place.landmark.text,
      district: _place.district.text,
      state: _place.state.text,
      pincode: _place.pincode.text,
      isDefault: _isDefault,
    );

    final failure = await viewModel.save(input, addressId: widget.addressId);
    if (!mounted) return;

    if (failure == null) {
      showToast(context, _isEditing ? 'Address updated' : 'Address saved');
      context.pop();
    } else if (failure is ValidationFailure) {
      // Re-run validation so the server's per-field messages appear inline,
      // once the fields have been rebuilt with them.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      _form.currentState!.validateAndReveal();
    }
  }

  @override
  Widget build(BuildContext context) {
    final saving = ref.watch(addressFormViewModelProvider);
    if (_isEditing) {
      final existing = ref
          .watch(addressesViewModelProvider)
          .currentValue
          ?.where((a) => a.id == widget.addressId)
          .firstOrNull;
      if (existing != null) _prefill(existing);
    }

    return Scaffold(
      appBar: FlorexTitleBar(title: _isEditing ? 'Edit address' : 'Add an address'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 17, 16, 30),
        children: [
          const Breadcrumb(['Home', 'Addresses']),
          const SizedBox(height: 15),
          CheckoutHero(
            kicker: 'Delivery details',
            title: _isEditing ? 'Edit Address' : 'Add a New Address',
            intro: 'Enter the recipient and delivery details for your FLOREX order.',
          ),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.fromLTRB(13, 15, 13, 15),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFF0E4EA)),
              borderRadius: BorderRadius.circular(AppDimens.radiusMd),
            ),
            child: FlorexForm(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Address information', style: AppText.h4),
                  const SizedBox(height: 14),
                  if (NoticeStrip.forFailure(saving.formFailure) case final Widget notice)
                    notice,
                  FlorexField(
                    label: 'Recipient name',
                    controller: _name,
                    isRequired: true,
                    hint: 'Enter full name',
                    serverError: saving.errorFor('recipient_name'),
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    validator: (value) =>
                        value.length < 2 ? 'Please enter the recipient\'s full name.' : null,
                  ),
                  FlorexField(
                    label: 'Mobile number',
                    controller: _phone,
                    isRequired: true,
                    hint: '10-digit mobile number',
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autofillHints: const [AutofillHints.telephoneNumber],
                    serverError: saving.errorFor('recipient_phone'),
                    textInputAction: TextInputAction.next,
                    validator: (value) => RegExp(r'^[6-9]\d{9}$').hasMatch(value)
                        ? null
                        : 'Please enter a valid 10-digit Indian mobile number.',
                  ),
                  StandardAddressFields(
                    controllers: _place,
                    errorFor: saving.errorFor,
                    onPincodeComplete: _fillPlace,
                  ),
                  FlorexField(
                    label: 'Label (optional)',
                    controller: _label,
                    hint: 'Home, Work, Mum\'s place',
                    serverError: saving.errorFor('label'),
                  ),
                  DefaultAddressToggle(
                    value: _isDefault,
                    onChanged: (value) => setState(() => _isDefault = value),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: PrimaryButton(
                          label: _isEditing ? 'Update address' : 'Save address',
                          height: 45,
                          isBusy: saving.isSaving,
                          onPressed: _save,
                        ),
                      ),
                      const SizedBox(width: 9),
                      SizedBox(
                        width: 110,
                        child: SecondaryButton(
                          label: 'Cancel',
                          height: 45,
                          onPressed: () => context.pop(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Text(
                    'FLOREX delivers to configured Nashik PIN codes. Your PIN code is '
                    'checked for serviceability before the order is confirmed.',
                    style: AppText.micro,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

