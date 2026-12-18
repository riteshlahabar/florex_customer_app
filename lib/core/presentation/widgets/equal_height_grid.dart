import 'package:flutter/widgets.dart';

/// A grid whose rows are as tall as their tallest cell.
///
/// `GridView` needs a cell height up front, and any fixed number is wrong as
/// soon as a name wraps or the customer turns the phone's text size up. Here
/// the content decides, and every cell in a row is stretched to match. Only
/// for lists that are already a page long: every cell is built at once.
class EqualHeightGrid extends StatelessWidget {
  const EqualHeightGrid({
    required this.itemCount,
    required this.itemBuilder,
    required this.spacing,
    this.columns = 2,
    super.key,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double spacing;
  final int columns;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var first = 0; first < itemCount; first += columns)
            Padding(
              padding: EdgeInsets.only(top: first == 0 ? 0 : spacing),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = first; i < first + columns; i++) ...[
                      if (i > first) SizedBox(width: spacing),
                      Expanded(
                        child: i < itemCount ? itemBuilder(context, i) : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
}
