import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/network/api_response.dart';
import 'product.dart';
import 'product_card.dart';
import 'review.dart';

/// Everything the product page shows, from one `GET /products/{slug}`.
@immutable
class ProductDetail {
  const ProductDetail({
    required this.product,
    required this.related,
    required this.reviews,
    required this.ratingBreakdown,
    required this.approvedReviewCount,
    this.myReviewStatus,
  });

  factory ProductDetail.fromJson(Map<String, dynamic> json) {
    final reviews = json.objOrNull('reviews') ?? const <String, dynamic>{};
    final breakdown = json['rating_breakdown'];
    return ProductDetail(
      product: Product.fromJson(json.obj('product')),
      related: json.list('related', ProductCard.fromJson),
      reviews: Paged(
        items: reviews.list('data', Review.fromJson),
        meta: PageMeta.fromMeta(reviews.objOrNull('meta') ?? const {}),
      ),
      ratingBreakdown: {
        if (breakdown is Map)
          for (final e in breakdown.entries)
            if (int.tryParse('${e.key}') != null && e.value is num) int.parse('${e.key}'): (e.value as num).toInt(),
      },
      approvedReviewCount: json.intOrNull('approved_review_count') ?? 0,
      myReviewStatus: MyReviewStatus.maybe(json['my_review_status']),
    );
  }

  final Product product;
  final List<ProductCard> related;
  final Paged<Review> reviews;

  /// Approved review count per star, 1 to 5.
  final Map<int, int> ratingBreakdown;
  final int approvedReviewCount;

  /// This customer's own review of the product; null for a guest or when
  /// they have not written one.
  final MyReviewStatus? myReviewStatus;
}
