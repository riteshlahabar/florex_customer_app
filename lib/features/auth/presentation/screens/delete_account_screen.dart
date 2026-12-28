import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../account_deletion_view_model.dart';
import '../session_view_model.dart';
import '../widgets/deletion_code_step.dart';
import '../widgets/deletion_summary.dart';

/// Deleting the account from inside the app, as both app stores require: what
/// goes and what stays, then a code sent on WhatsApp.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _form = GlobalKey<FlorexFormState>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    // Looked up now: this page needs a session, so it is left as soon as the
    // account is gone.
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final isDeleted = await ref.read(accountDeletionViewModelProvider.notifier).delete(_code.text);
    if (isDeleted) {
      router.go(Routes.home);
      showToastOn(messenger, 'Your account has been deleted');
      return;
    }

    // Once the field has been rebuilt with the message about it.
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) _form.currentState?.validateAndReveal();
  }

  Future<void> _sendCode() async {
    _code.clear();
    await ref.read(accountDeletionViewModelProvider.notifier).sendCode();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(accountDeletionViewModelProvider);
    final phone = ref.watch(sessionViewModelProvider.select((session) => session.value?.phone));

    return Scaffold(
      appBar: const FlorexTitleBar(title: 'Delete my account'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppDimens.gutter, AppDimens.gapLg, AppDimens.gutter, AppDimens.gapXl),
        children: [
          const DeletionSummary(),
          const SizedBox(height: AppDimens.gapLg),
          DeletionCodeStep(
            formKey: _form,
            state: state,
            code: _code,
            phone: phone,
            onSendCode: _sendCode,
            onDelete: _delete,
            onOpenOrders: () => context.goTo(Routes.orders),
          ),
          Center(
            child: LinkButton(
              label: 'Keep my account',
              onPressed: state.isBusy ? null : () => GoRouter.of(context).replaceWith(Routes.profile),
            ),
          ),
        ],
      ),
    );
  }
}
