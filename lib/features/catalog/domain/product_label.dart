/// The labels staff can put on a product, by the value the API sends.
enum ProductLabel {
  seasonal('seasonal', 'Seasonal'),
  popular('popular', 'Popular'),
  bestSelling('best_selling', 'Best selling');

  const ProductLabel(this.value, this.label);

  final String value;
  final String label;

  /// The labels in [values], in this order; one this app does not know is left out.
  static List<ProductLabel> listFrom(Object? values) =>
      values is List ? ProductLabel.values.where((label) => values.contains(label.value)).toList(growable: false) : const [];
}
