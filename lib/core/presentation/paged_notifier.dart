import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../error/error_mapper.dart';
import '../error/failure.dart';
import '../network/api_response.dart';
import 'async_value_x.dart';

/// The state of an infinitely scrolling list.
@immutable
class PagedState<T> {
  const PagedState({required this.items, required this.meta, this.isLoadingMore = false, this.loadMoreError});

  final List<T> items;
  final PageMeta meta;
  final bool isLoadingMore;
  final Failure? loadMoreError;

  bool get hasMore => meta.hasMore;

  PagedState<T> copyWith({List<T>? items, PageMeta? meta, bool? isLoadingMore, Failure? loadMoreError}) => PagedState(
        items: items ?? this.items,
        meta: meta ?? this.meta,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        loadMoreError: loadMoreError,
      );
}

/// Base for every paginated list (products, search, orders, notifications,
/// wishlist). A new list is a subclass with one [fetchPage] - the paging logic
/// itself is never edited (open/closed).
///
/// Every change below starts from [CurrentAsyncValue.currentValue]: a list that
/// is being loaded again must not be put back as it was, prices included.
abstract class PagedNotifier<T> extends AsyncNotifier<PagedState<T>> {
  Future<Paged<T>> fetchPage(int page);

  @override
  Future<PagedState<T>> build() async {
    final first = await fetchPage(1);
    return PagedState(items: first.items, meta: first.meta);
  }

  Future<void> loadMore() async {
    // This build's own ref: once the list is built again (the customer signed
    // out, a filter changed) it is unmounted and the late page is dropped.
    final ref = this.ref;
    final current = state.currentValue;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await fetchPage(current.meta.currentPage + 1);
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(items: [...current.items, ...next.items], meta: next.meta, isLoadingMore: false));
    } catch (error) {
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(isLoadingMore: false, loadMoreError: const ErrorMapper().map(error)));
    }
  }

  /// Replaces one item in place (e.g. a notification marked read).
  void replaceWhere(bool Function(T item) test, T Function(T item) update) {
    final current = state.currentValue;
    if (current == null) return;
    state = AsyncData(current.copyWith(items: [for (final item in current.items) test(item) ? update(item) : item]));
  }

  /// Drops items in place (e.g. a deleted notification, an unsaved product).
  void removeWhere(bool Function(T item) test) {
    final current = state.currentValue;
    if (current == null) return;
    state = AsyncData(current.copyWith(items: current.items.where((item) => !test(item)).toList(growable: false)));
  }
}
