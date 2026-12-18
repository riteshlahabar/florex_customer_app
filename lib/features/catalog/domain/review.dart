import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/server_date.dart';

@immutable
class Review {
  const Review({
    required this.id,
    required this.rating,
    required this.author,
    required this.isVerified,
    this.body,
    this.postedOn,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json.integer('id'),
        rating: json.integer('rating'),
        body: json.strOrNull('body'),
        author: json.strOrNull('author') ?? '',
        isVerified: json.flag('is_verified'),
        postedOn: ServerDate.maybe(json['posted_on'], json['posted_on_iso']),
      );

  final int id;
  final int rating;
  final String? body;
  final String author;
  final bool isVerified;
  final ServerDate? postedOn;
}

/// Where the signed-in customer's own review of a product stands, as the
/// product page's `my_review_status` says.
enum MyReviewStatus {
  pending,
  approved,
  rejected;

  /// Null for a guest, a customer who has not reviewed it, or a value this
  /// app does not know.
  static MyReviewStatus? maybe(Object? value) =>
      values.where((status) => status.name == value).firstOrNull;
}
