import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../delivery_providers.dart';

/// "Do you deliver to my PIN?" - the blush box from the product page.
///
/// An unserviceable PIN is a normal answer, not an error: it is shown in the
/// panel, in the colour that says no, and the customer can try another.
class PincodeCheckPanel extends ConsumerStatefulWidget {
  const PincodeCheckPanel({
    this.title = 'Select delivery location',
    this.helper = 'Delivery is available only in configured Nashik service areas.',
    this.onServiceable,
    super.key,
  });

  final String title;
  final String helper;

  /// Called with the PIN once the server confirms it is serviceable.
  final ValueChanged<String>? onServiceable;

  @override
  ConsumerState<PincodeCheckPanel> createState() => _PincodeCheckPanelState();
}

class _PincodeCheckPanelState extends ConsumerState<PincodeCheckPanel> {
  final _controller = TextEditingController();
  String? _localError;
  bool _isChecking = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final pincode = _controller.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(pincode)) {
      setState(() => _localError = 'Please enter a valid 6-digit PIN code.');
      return;
    }

    setState(() {
      _localError = null;
      _isChecking = true;
    });

    final failure = await ref.read(pincodeCheckViewModelProvider.notifier).check(pincode);
    if (!mounted) return;
    setState(() {
      _isChecking = false;
      _localError = failure?.message;
    });

    final result = ref.read(pincodeCheckViewModelProvider);
    if (failure == null && (result?.isServiceable ?? false)) {
      widget.onServiceable?.call(pincode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(pincodeCheckViewModelProvider);

    return TintedPanel(
      color: const Color(0xFFFAF6F8),
      borderColor: AppColors.line,
      padding: const EdgeInsets.all(13),
      child: Column(
        // Only as tall as its content, so the CHANGE sheet hugs the panel.
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.my_location_outlined, size: 13, color: AppColors.plum),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  widget.title,
                  style: AppText.caption.copyWith(color: AppColors.plum, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // The box and the button share one height: the theme's own padding
          // makes the box AppDimens.fieldHeight, and the button stretches with
          // it when the phone's text size makes it taller.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    style: AppText.input,
                    cursorColor: AppColors.plum,
                    onSubmitted: (_) => _check(),
                    decoration: const InputDecoration(hintText: 'Enter Nashik PIN code'),
                  ),
                ),
                const SizedBox(width: 7),
                FilledButton(
                  onPressed: _isChecking ? null : _check,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, AppDimens.fieldHeight),
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                  ),
                  child: _isChecking
                      ? const SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(strokeWidth: 1.8, color: AppColors.card),
                        )
                      : const Text('CHECK'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(widget.helper, style: AppText.micro),
          if (_localError case final String error)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                error,
                style: AppText.micro.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700),
              ),
            )
          else if (result != null)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                result.isServiceable
                    ? '${result.areaName ?? result.pincode} · delivery ${result.deliveryCharge.display}'
                    : 'We do not deliver to ${result.pincode} yet.',
                style: AppText.micro.copyWith(
                  color: result.isServiceable ? AppColors.green : AppColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Opens the PIN check as a bottom sheet, for the home screen's "CHANGE".
Future<void> showPincodeSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      // The sheet's own context, so the padding follows the keyboard.
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppDimens.gutter,
          AppDimens.gapLg,
          AppDimens.gutter,
          AppDimens.gapLg + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: const PincodeCheckPanel(title: 'Where should we deliver?'),
      ),
    );
