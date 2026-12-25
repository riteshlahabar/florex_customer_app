/// The customer fields as the API names them, so a server message lands on the
/// field it is about.
abstract final class CustomerFields {
  static const phone = 'phone';
  static const code = 'code';
  static const name = 'name';
  static const email = 'email';
  static const customerType = 'customer_type';
  static const businessName = 'business_name';
  static const gstin = 'gstin';

  static const business = {customerType, businessName, gstin};
  static const signUp = {name, email, ...business};

  /// Loose on purpose: the server is the authority on an address, and a clever
  /// pattern only rejects ones that work.
  static final _email = RegExp(r'^[^@\s]+@[^@\s.]+\.[^@\s]{2,}$');

  static String? emailError(String value) =>
      _email.hasMatch(value.trim()) ? null : 'Enter a valid email address, like you@example.com.';

  static String? nameError(String value) => value.trim().length < 2 ? 'Please enter your full name.' : null;
}
