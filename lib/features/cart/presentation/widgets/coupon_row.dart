import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cart_view_model.dart';

/// Applying and removing a coupon.
///
/// A refused code is reported in place and the cart is untouched - the
/// view-model returns the failure rather than replacing the cart with it.
class CouponRow extends ConsumerStatefulWidget {
  const CouponRow({required this.appliedCode, super.key});

  final String? appliedCode;

  @override
  ConsumerState<CouponRow> createState() => _CouponRowState();
}

class _CouponRowState extends ConsumerState<CouponRow> {
  final _controller = TextEditingController();
  String? _error;
  bool _isBusy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final code = _controller.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Enter a coupon code.');
      return;
    }

    setState(() {
      _error = null;
      _isBusy = true;
    });
    final failure = await ref.read(cartViewModelProvider.notifier).applyCoupon(code);
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _error = failure?.message;
    });
    if (failure == null) {
      _controller.clear();
      showToast(context, 'Coupon applied');
    }
  }

  Future<void> _remove() async {
    setState(() => _isBusy = true);
    final failure = await ref.read(cartViewModelProvider.notifier).removeCoupon();
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _error = failure?.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.appliedCode case final String code) {
      return Container(
        padding: const EdgeInsets.fromLTRB(11, 9, 5, 9),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F9F0),
          borderRadius: BorderRadius.circular(AppDimens.radiusXs),
        ),
        child: Row(
          children: [
            const Icon(Icons.local_offer_outlined, size: 13, color: AppColors.green),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                '$code applied',
                style: AppText.micro.copyWith(
                  color: AppColors.green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: _isBusy ? null : _remove,
              child: Text('REMOVE', style: AppText.micro.copyWith(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The theme's own padding and text size, so the field is the same
        // height as every other input (AppDimens.fieldHeight), and the button
        // stretches with it when larger text makes it taller.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  style: AppText.input,
                  cursorColor: AppColors.plum,
                  onSubmitted: (_) => _apply(),
                  decoration: const InputDecoration(hintText: 'Coupon code'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _isBusy ? null : _apply,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, AppDimens.fieldHeight),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                child: _isBusy
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(strokeWidth: 1.8),
                      )
                    : const Text('APPLY'),
              ),
            ],
          ),
        ),
        if (_error case final String error)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              error,
              style: AppText.micro.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }
}
