/// The checkout flow, in order: the one definition the step indicator and
/// every step's "Step n of N" header read, so the two cannot disagree.
enum CheckoutFlowStep {
  cart('Cart'),
  address('Address'),
  schedule('Schedule'),
  payment('Payment');

  const CheckoutFlowStep(this.label);

  /// The step's name under its number in the indicator.
  final String label;

  /// "Step 2 of 4" - this step's position out of the whole flow.
  String get position => 'Step ${index + 1} of ${values.length}';
}
