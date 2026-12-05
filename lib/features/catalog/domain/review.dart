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
