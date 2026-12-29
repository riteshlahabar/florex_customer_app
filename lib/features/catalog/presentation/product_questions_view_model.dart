import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_response.dart';
import '../../../core/presentation/paged_notifier.dart';
import '../domain/product_question.dart';
import 'question_providers.dart';

/// The published questions of one product, newest first.
class ProductQuestionsViewModel extends PagedNotifier<ProductQuestion> {
  ProductQuestionsViewModel(this.productSlug);

  final String productSlug;

  @override
  Future<Paged<ProductQuestion>> fetchPage(int page) =>
      ref.watch(questionRepositoryProvider).questions(productSlug, page: page);
}

final productQuestionsViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<ProductQuestionsViewModel, PagedState<ProductQuestion>, String>(ProductQuestionsViewModel.new);
