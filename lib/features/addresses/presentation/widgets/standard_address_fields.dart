import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/presentation/widgets/florex_field.dart';
import '../../domain/address.dart';

/// The text of the standard address fields, owned by the form screen.
class StandardAddressControllers {
  final address = TextEditingController();
  final area = TextEditingController();
  final city = TextEditingController();
  final landmark = TextEditingController();
  final district = TextEditingController();
  final state = TextEditingController();
  final pincode = TextEditingController();

  /// What the PIN lookup last wrote, so it only ever replaces its own text.
  final _filled = <TextEditingController, String>{};

  void prefill(Address saved) {
    address.text = saved.fullAddress;
    area.text = saved.area;
    city.text = saved.city ?? '';
    landmark.text = saved.landmark ?? '';
    district.text = saved.district ?? '';
    state.text = saved.state ?? '';
    pincode.text = saved.pincode;
  }

  bool get needsPlace => district.text.trim().isEmpty || state.text.trim().isEmpty;

  /// Fills a blank district and state from the PIN. Both stay editable.
  void fillPlace({String? districtName, String? stateName}) {
    _fill(district, districtName);
    _fill(state, stateName);
  }

  void _fill(TextEditingController controller, String? value) {
    final isOurs = controller.text.trim().isEmpty || controller.text == _filled[controller];
    if (value == null || !isOurs) return;
    controller.text = value;
    _filled[controller] = value;
  }

  void dispose() {
    for (final controller in [address, area, city, landmark, district, state, pincode]) {
      controller.dispose();
    }
  }
}

/// Address, Area / Locality, City / Village, Landmark, District, State, PIN
/// code - in that order, all required but the landmark.
class StandardAddressFields extends StatelessWidget {
  const StandardAddressFields({
    required this.controllers,
    required this.errorFor,
    required this.onPincodeComplete,
    super.key,
  });

  final StandardAddressControllers controllers;

  /// The server's message for a field, by its API name.
  final String? Function(String field) errorFor;
  final ValueChanged<String> onPincodeComplete;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FlorexField(
            label: 'Address',
            controller: controllers.address,
            isRequired: true,
            hint: 'House / flat number, building, street',
            maxLines: 3,
            maxLength: 500,
            serverError: errorFor('full_address'),
            validator: (value) => value.length < 5 ? 'Please enter the full address.' : null,
          ),
          _line('Area / Locality', controllers.area, 'area', maxLength: 120),
          _line('City / Village', controllers.city, 'city'),
          _line('Landmark (optional)', controllers.landmark, 'landmark', isRequired: false, maxLength: 120),
          _line('District', controllers.district, 'district', maxLength: 80),
          _line('State', controllers.state, 'state'),
          FlorexField(
            label: 'PIN code',
            controller: controllers.pincode,
            isRequired: true,
            hint: '6-digit PIN',
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              TextInputFormatter.withFunction((before, after) {
                if (after.text.length == 6 && after.text != before.text) onPincodeComplete(after.text);
                return after;
              }),
            ],
            serverError: errorFor('pincode'),
            textInputAction: TextInputAction.next,
            validator: (value) =>
                RegExp(r'^\d{6}$').hasMatch(value) ? null : 'Please enter a valid 6-digit PIN code.',
          ),
        ],
      );

  Widget _line(
    String label,
    TextEditingController controller,
    String field, {
    bool isRequired = true,
    int maxLength = 60,
  }) =>
      FlorexField(
        label: label,
        controller: controller,
        isRequired: isRequired,
        maxLength: maxLength,
        serverError: errorFor(field),
        textInputAction: TextInputAction.next,
        validator: (value) => isRequired && value.length < 2 ? 'Please enter at least 2 letters.' : null,
      );
}
