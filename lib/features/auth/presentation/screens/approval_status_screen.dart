import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/async_view.dart';
import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../../domain/approval_status.dart';
import '../../domain/user.dart';
import '../approval_look.dart';
import '../session_view_model.dart';

/// Whether FLOREX has approved the account, what staff wrote about it, and
/// what the customer can do now. Asks the server again when it opens and on
/// pull to refresh.
class ApprovalStatusScreen extends ConsumerStatefulWidget {
  const ApprovalStatusScreen({super.key});

  @override
  ConsumerState<ApprovalStatusScreen> createState() => _ApprovalStatusScreenState();
}

class _ApprovalStatusScreenState extends ConsumerState<ApprovalStatusScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(sessionViewModelProvider.notifier).refreshUser();
    });
  }

  Future<void> _refresh() async {
    final failure = await ref.read(sessionViewModelProvider.notifier).refreshUser();
    if (mounted && failure != null) showFailureToast(context, failure);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const FlorexTitleBar(title: 'Account status'),
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 18, AppDimens.gutter, AppDimens.gapXl),
            children: [
              AsyncView<User?>(
                value: ref.watch(sessionViewModelProvider),
                onRetry: () => ref.invalidate(sessionViewModelProvider),
                // Signed out: the router is already on its way to sign-in.
                builder: (context, user) => user == null ? const SizedBox.shrink() : _Status(user, onRefresh: _refresh),
              ),
            ],
          ),
        ),
      );
}

class _Status extends StatelessWidget {
  const _Status(this.user, {required this.onRefresh});

  final User user;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final status = user.approvalStatus;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FlorexCard(
          padding: const EdgeInsets.all(AppDimens.gapXl),
          child: Column(
            children: [
              Icon(status.icon, size: 40, color: status.color),
              const SizedBox(height: AppDimens.gapMd),
              Text(status.title, style: AppText.h3, textAlign: TextAlign.center),
              if (user.approvalMessage case final String message) ...[
                const SizedBox(height: AppDimens.gapSm),
                Text(message, style: AppText.bodySmall, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
        if (user.approvalNote case final String note when status != ApprovalStatus.approved) ...[
          const SizedBox(height: AppDimens.gapMd),
          TintedPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status == ApprovalStatus.infoRequested ? 'What FLOREX needs' : 'Note from FLOREX',
                  style: AppText.label,
                ),
                const SizedBox(height: AppDimens.gapXs),
                Text(note, style: AppText.bodySmall),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppDimens.gapLg),
        ..._actions(context, status),
      ],
    );
  }

  List<Widget> _actions(BuildContext context, ApprovalStatus status) {
    final browse = LinkButton(label: 'Browse flowers', onPressed: () => context.go(Routes.shop));

    return switch (status) {
      ApprovalStatus.pending => [
          SecondaryButton(label: 'Check again', onPressed: onRefresh),
          browse,
        ],
      ApprovalStatus.infoRequested => [
          PrimaryButton(
            label: 'Update my details',
            onPressed: () => GoRouter.of(context).replaceWith(Routes.profile),
          ),
          browse,
        ],
      ApprovalStatus.approved => [
          PrimaryButton(label: 'Start shopping', onPressed: () => context.go(Routes.shop)),
        ],
      ApprovalStatus.rejected || ApprovalStatus.suspended => [
          PrimaryButton(label: 'Contact FLOREX', onPressed: () => context.goTo(Routes.help)),
          browse,
        ],
    };
  }
}
