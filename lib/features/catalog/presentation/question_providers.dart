import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../data/question_repository_impl.dart';
import '../domain/content_report.dart';
import '../domain/question_repository.dart';

final _questionRepositoryImplProvider =
    Provider<QuestionRepositoryImpl>((ref) => QuestionRepositoryImpl(ref.watch(apiClientProvider)));

final questionRepositoryProvider = Provider<QuestionRepository>((ref) => ref.watch(_questionRepositoryImplProvider));

final contentReporterProvider = Provider<ContentReporter>((ref) => ref.watch(_questionRepositoryImplProvider));
