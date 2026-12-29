import '../../../core/network/api_response.dart';
import 'product_question.dart';

/// Reading and asking questions about a product.
abstract interface class QuestionRepository {
  Future<Paged<ProductQuestion>> questions(String productSlug, {int page = 1});

  /// The question waits for FLOREX to check it. Returns the server's thank-you.
  Future<String> ask(String productSlug, String question);
}
