import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/app_dimens.dart';
import '../paged_notifier.dart';
import 'async_view.dart';
import 'equal_height_grid.dart';
import 'florex_buttons.dart';
import 'notice_strip.dart';

/// A paged list rendered the way the design draws it: the items, then a
/// "LOAD MORE" button while the server says there are more.
///
/// Explicit paging rather than infinite scroll, because that is what the
/// mockups show. A failed page keeps the items already on screen and offers
/// the button again.
class PagedGrid<T> extends StatelessWidget {
  const PagedGrid({
    required this.state,
    required this.onRetry,
    required this.onLoadMore,
    required this.itemBuilder,
    required this.emptyState,
    this.gridSpacing,
    this.separator = AppDimens.gapMd,
    this.header,
    super.key,
  });

  final AsyncValue<PagedState<T>> state;
  final VoidCallback onRetry;
  final VoidCallback onLoadMore;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget emptyState;

  /// The gap between the cells of a two-column grid; leave null for a
  /// one-per-row list.
  final double? gridSpacing;

  final double separator;

  /// Built with the item count once the page has loaded (the "12 products"
  /// toolbar), so it can report what the server actually returned.
  final Widget Function(BuildContext context, PagedState<T> page)? header;

  @override
  Widget build(BuildContext context) => AsyncView<PagedState<T>>(
        value: state,
        onRetry: onRetry,
        builder: (context, page) {
          if (page.items.isEmpty) {
            return Column(
              children: [
                if (header case final builder?) builder(context, page),
                emptyState,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header case final builder?) builder(context, page),
              if (gridSpacing case final spacing?)
                EqualHeightGrid(
                  spacing: spacing,
                  itemCount: page.items.length,
                  itemBuilder: (context, i) => itemBuilder(context, page.items[i]),
                )
              else
                for (var i = 0; i < page.items.length; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: i == page.items.length - 1 ? 0 : separator),
                    child: itemBuilder(context, page.items[i]),
                  ),
              if (page.loadMoreError case final failure?)
                Padding(
                  padding: const EdgeInsets.only(top: AppDimens.gapMd),
                  child: NoticeStrip(message: failure.message, onRetry: onLoadMore),
                ),
              if (page.hasMore)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppDimens.gapXl),
                  child: Center(
                    child: SizedBox(
                      width: 170,
                      child: SecondaryButton(
                        label: 'Load more',
                        isBusy: page.isLoadingMore,
                        onPressed: onLoadMore,
                        height: AppDimens.buttonHeightSm,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );
}
