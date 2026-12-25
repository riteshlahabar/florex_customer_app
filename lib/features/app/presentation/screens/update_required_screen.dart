import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_logo.dart';
import '../../../../core/presentation/widgets/phone_frame.dart';
import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../update_providers.dart';

/// Stands in place of the whole app when this version is too old to be served:
/// there is nothing to go back to, only the update.
class UpdateRequiredScreen extends ConsumerWidget {
  const UpdateRequiredScreen({super.key});

  Future<void> _update(BuildContext context, WidgetRef ref, Uri store) async {
    final isOpen = await ref.read(externalLinkOpenerProvider).open(store);
    if (!isOpen && context.mounted) showToast(context, 'Please open the app store and update FLOREX.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeLinkProvider);

    return PhoneFrame(
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimens.gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: FlorexLogo(width: 150, height: 56)),
                  const SizedBox(height: AppDimens.gapXl),
                  Text('Please update FLOREX', style: AppText.h2, textAlign: TextAlign.center),
                  const SizedBox(height: AppDimens.gapMd),
                  Text(
                    'This version of the app no longer works. Your account, cart and orders are safe and '
                    'will be there after the update.',
                    style: AppText.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimens.gapXl),
                  if (store == null)
                    Text(
                      'Open the app store on your phone and update FLOREX.',
                      style: AppText.label,
                      textAlign: TextAlign.center,
                    )
                  else
                    PrimaryButton(label: 'UPDATE NOW', onPressed: () => _update(context, ref, store)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
