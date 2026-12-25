/// Whether FLOREX has let this customer see prices and buy. Only [approved]
/// does. Mirrors `Customers\Enums\ApprovalStatus` on the backend.
enum ApprovalStatus {
  pending('pending', title: 'Waiting for approval', priceLabel: 'Awaiting approval'),
  infoRequested('info_requested', title: 'More information needed', priceLabel: 'Awaiting approval'),
  approved('approved', title: 'Account approved', priceLabel: ''),
  rejected('rejected', title: 'Account not approved', priceLabel: 'Account not approved'),
  suspended('suspended', title: 'Account suspended', priceLabel: 'Account suspended');

  const ApprovalStatus(this.apiValue, {required this.title, required this.priceLabel});

  /// A missing or unknown value stays closed: only the server opens prices.
  factory ApprovalStatus.fromApi(String? value) =>
      values.where((status) => status.apiValue == value).firstOrNull ?? pending;

  final String apiValue;
  final String title;

  /// What stands where a price would be.
  final String priceLabel;
}
