import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../update_providers.dart';

/// "A new version is ready", at the top of Home. Nothing when the app is up to
/// date, when the store address is not set, or after "Later".
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  Future<void> _update(BuildContext context, WidgetRef ref) async {
    final store = ref.read(storeLinkProvider);
    final isOpen = store != null && await ref.read(externalLinkOpenerProvider).open(store);
    if (!isOpen && context.mounted) showToast(context, 'Please open the app store and update FLOREX.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(updateSuggestionProvider)) return const SizedBox.shrink();

    return Container(
      color: AppColors.blushTint,
      padding: const EdgeInsets.fromLTRB(AppDimens.gutter, AppDimens.gapSm, AppDimens.gapSm, AppDimens.gapSm),
      child: Row(
        children: [
          Expanded(child: Text('A new version of FLOREX is ready.', style: AppText.caption)),
          LinkButton(label: 'Later', onPressed: ref.read(updateSuggestionProvider.notifier).dismiss),
          LinkButton(label: 'Update', onPressed: () => _update(context, ref)),
        ],
      ),
    );
  }
}
