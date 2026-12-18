/// Where an order stands, as the five steps the customer follows.
///
/// The API's fulfilment states (`OrderStatus` in the backend):
/// awaiting_confirmation, confirmed, processing, packed, dispatched,
/// delivered, and the closed ends rejected, cancelled and expired. Several of
/// them fold into one step here (processing and packed are both "being
/// prepared"). The status wording itself is always the server's label; these
/// step names only caption the progress rail.
enum OrderStage {
  placed('Placed'),
  confirmed('Confirmed'),
  preparing('Preparing'),
  outForDelivery('Out for delivery'),
  delivered('Delivered');

  const OrderStage(this.caption);

  final String caption;

  /// The states after which nothing more happens to an order.
  static const closedStatuses = {'delivered', 'cancelled', 'rejected', 'expired'};

  /// True while the order is still on its way to the customer.
  static bool isActive(String status) => !closedStatuses.contains(status);

  /// The step [status] has reached. An unknown or retired status is treated
  /// as just placed rather than guessed further along.
  static OrderStage of(String status) => switch (status) {
        'confirmed' => confirmed,
        'processing' || 'packed' || 'preparing' => preparing,
        'dispatched' || 'out_for_delivery' => outForDelivery,
        'delivered' => delivered,
        _ => placed,
      };
}
