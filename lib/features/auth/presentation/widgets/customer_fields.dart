import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/presentation/widgets/florex_field.dart';
import '../../domain/business_details.dart';
import '../../domain/customer_fields.dart';
import '../business_details_controller.dart';
import 'customer_type_field.dart';

/// The server's message for one field, by its API name; null when it has none.
typedef FieldErrorOf = String? Function(String field);

/// The customer's fields, shared by sign-up and the profile so the two ask for
/// the same thing in the same words.

class FullNameField extends StatelessWidget {
  const FullNameField({required this.controller, required this.errorOf, super.key});

  final TextEditingController controller;
  final FieldErrorOf errorOf;

  @override
  Widget build(BuildContext context) => FlorexField(
    label: 'Full name',
    controller: controller,
    isRequired: true,
    hint: 'Enter your full name',
    maxLength: 100,
    textInputAction: TextInputAction.next,
    autofillHints: const [AutofillHints.name],
    serverError: errorOf(CustomerFields.name),
    validator: CustomerFields.nameError,
  );
}

class EmailField extends StatelessWidget {
  const EmailField({required this.controller, required this.errorOf, super.key});

  final TextEditingController controller;
  final FieldErrorOf errorOf;

  @override
  Widget build(BuildContext context) => FlorexField(
    label: 'Email address',
    controller: controller,
    isRequired: true,
    hint: 'you@example.com',
    helper: 'For your order emails.',
    maxLength: 255,
    keyboardType: TextInputType.emailAddress,
    textInputAction: TextInputAction.next,
    autofillHints: const [AutofillHints.email],
    serverError: errorOf(CustomerFields.email),
    validator: CustomerFields.emailError,
  );
}

/// Individual or Business and, for a business, its name and GSTIN.
class BusinessFields extends StatelessWidget {
  const BusinessFields({required this.controller, required this.errorOf, super.key});

  final BusinessDetailsController controller;
  final FieldErrorOf errorOf;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CustomerTypeField(controller: controller.type, serverError: errorOf(CustomerFields.customerType)),
      ValueListenableBuilder(
        valueListenable: controller.type,
        builder: (context, type, _) => type != CustomerType.business
            ? const SizedBox.shrink()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FlorexField(
                    label: 'Business name',
                    controller: controller.businessName,
                    isRequired: true,
                    hint: 'Your business name',
                    maxLength: BusinessDetails.maxBusinessNameLength,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.organizationName],
                    serverError: errorOf(CustomerFields.businessName),
                  ),
                  FlorexField(
                    label: 'GSTIN',
                    controller: controller.gstin,
                    hint: '15-character GSTIN',
                    helper: 'Optional.',
                    maxLength: BusinessDetails.gstinLength,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9A-Za-z]'))],
                    serverError: errorOf(CustomerFields.gstin),
                    validator: (value) => value.isEmpty || BusinessDetails.isGstin(value)
                        ? null
                        : 'Enter a valid 15-character GSTIN, or leave it empty.',
                  ),
                ],
              ),
      ),
    ],
  );
}
