import '../../../core/json/json_reader.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_response.dart';
import '../domain/content_report.dart';
import '../domain/product_question.dart';
import '../domain/question_repository.dart';

/// Product questions, and reports of reviews, questions and answers.
class QuestionRepositoryImpl implements QuestionRepository, ContentReporter {
  QuestionRepositoryImpl(this._api);

  final ApiClient _api;

  /// As many as the website shows at a time.
  static const _perPage = 5;

  @override
  Future<Paged<ProductQuestion>> questions(String productSlug, {int page = 1}) async {
    final response = await _api.get('${_product(productSlug)}/questions', query: {'page': page, 'per_page': _perPage});
    return Paged(
      items: response.objects.map(ProductQuestion.fromJson).toList(growable: false),
      meta: PageMeta.fromMeta(response.meta),
    );
  }

  @override
  Future<String> ask(String productSlug, String question) async =>
      _thanks(await _api.post('${_product(productSlug)}/questions', body: {'question': question.trim()}));

  @override
  Future<String> report(ReportedContent content, {required ReportReason reason, String? note}) async => _thanks(
        await _api.post(
          '${_product(content.productSlug)}/report/${content.target.name}/${content.id}',
          body: {
            'reason': reason.name,
            if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          },
        ),
      );

  static String _product(String slug) => '/products/${Uri.encodeComponent(slug)}';

  static String _thanks(ApiResponse response) => response.object.strOrNull('message') ?? 'Thank you.';
}
