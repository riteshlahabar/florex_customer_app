import 'package:flutter/foundation.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/types/server_date.dart';

/// A published question about a product, and FLOREX's answer when there is one.
@immutable
class ProductQuestion {
  const ProductQuestion({
    required this.id,
    required this.question,
    required this.author,
    this.askedOn,
    this.answer,
    this.answeredOn,
  });

  factory ProductQuestion.fromJson(Map<String, dynamic> json) => ProductQuestion(
        id: json.integer('id'),
        question: json.str('question'),
        author: json.strOrNull('author') ?? '',
        askedOn: ServerDate.maybe(json['asked_on'], json['asked_on_iso']),
        answer: json.strOrNull('answer'),
        answeredOn: ServerDate.maybe(json['answered_on'], json['answered_on_iso']),
      );

  final int id;
  final String question;

  /// First name and last initial, as the server sends it.
  final String author;
  final ServerDate? askedOn;
  final String? answer;
  final ServerDate? answeredOn;
}
