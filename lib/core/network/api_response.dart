import 'package:flutter/foundation.dart';

/// A successful API envelope: `{ "data": ..., "meta": { ... } }`.
@immutable
class ApiResponse {
  const ApiResponse({required this.data, this.meta = const {}, this.statusCode = 200});

  final Object? data;
  final Map<String, dynamic> meta;
  final int statusCode;

  /// `data` as an object; throws [FormatException] when it is not one.
  Map<String, dynamic> get object {
    final value = data;
    if (value is Map<String, dynamic>) return value;
    throw const FormatException('Expected "data" to be an object.');
  }

  /// `data` as a list of objects.
  List<Map<String, dynamic>> get objects {
    final value = data;
    if (value is List) return value.whereType<Map<String, dynamic>>().toList(growable: false);
    throw const FormatException('Expected "data" to be a list.');
  }
}

/// Page metadata from a paginated envelope.
@immutable
class PageMeta {
  const PageMeta({required this.currentPage, required this.lastPage, required this.total});

  factory PageMeta.fromMeta(Map<String, dynamic> meta) => PageMeta(
        currentPage: (meta['current_page'] as num?)?.toInt() ?? 1,
        lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
        total: (meta['total'] as num?)?.toInt() ?? 0,
      );

  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;
}

/// One page of results.
@immutable
class Paged<T> {
  const Paged({required this.items, required this.meta});

  final List<T> items;
  final PageMeta meta;
}
