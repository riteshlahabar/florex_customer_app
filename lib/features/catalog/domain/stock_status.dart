/// Whether the API's `stock_status` on a card, a product or a variant says few
/// are left. Any other value, or none, leaves it to `is_in_stock`. How many are
/// left is never shown.
bool isLowStockIn(Map<String, dynamic> json) => json['stock_status'] == 'low_stock';
