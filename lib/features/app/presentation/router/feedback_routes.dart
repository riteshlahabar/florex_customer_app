import 'package:go_router/go_router.dart';

import '../../../catalog/domain/content_report.dart';
import '../../../catalog/presentation/screens/question_form_screen.dart';
import '../../../catalog/presentation/screens/report_form_screen.dart';
import '../../../catalog/presentation/screens/review_form_screen.dart';
import '../widgets/nav_scaffold.dart';
import '../widgets/nav_tabs.dart';
import 'app_routes.dart';

/// What a customer can write about a product, kept apart from the rest of the
/// route table: a review, a question, and a report of either.
final feedbackRoutes = <RouteBase>[
  GoRoute(
    path: '${Routes.review}/:slug',
    name: RouteNames.review,
    builder: (_, state) => NavScaffold(
      tab: NavTab.shop,
      child: ReviewFormScreen(
        productSlug: state.pathParameters['slug']!,
        productName: state.uri.queryParameters['name'],
      ),
    ),
  ),
  GoRoute(
    path: '${Routes.question}/:slug',
    name: RouteNames.question,
    builder: (_, state) => NavScaffold(
      tab: NavTab.shop,
      child: QuestionFormScreen(
        productSlug: state.pathParameters['slug']!,
        productName: state.uri.queryParameters['name'],
      ),
    ),
  ),
  GoRoute(
    path: '${Routes.report}/:slug/:target(${ReportTarget.pattern})/:id(\\d{1,18})',
    name: RouteNames.report,
    builder: (_, state) => NavScaffold(
      tab: NavTab.shop,
      child: ReportFormScreen(
        content: (
          productSlug: state.pathParameters['slug']!,
          target: ReportTarget.values.byName(state.pathParameters['target']!),
          id: int.parse(state.pathParameters['id']!),
        ),
        text: state.extra is String ? state.extra! as String : null,
      ),
    ),
  ),
];
