import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// The flat search bar the design puts under the header.
///
/// Give it [onChanged] to filter as the customer types, or [onTap] with
/// `readOnly: true` to make it a button that opens the search screen.
class SearchField extends StatelessWidget {
  const SearchField({
    required this.hint,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.readOnly = false,
    this.autofocus = false,
    this.trailing,
    super.key,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final bool readOnly;
  final bool autofocus;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
        height: AppDimens.searchHeight,
        padding: const EdgeInsets.only(left: 13, right: 6),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        ),
        child: Row(
          children: [
            const Icon(Icons.search, size: 17, color: AppColors.berry),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                onTap: onTap,
                readOnly: readOnly,
                autofocus: autofocus,
                textInputAction: TextInputAction.search,
                style: AppText.input,
                cursorColor: AppColors.plum,
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: AppText.bodySmall.copyWith(height: 1.3, color: const Color(0xFF977D89)),
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (trailing case final Widget widget) widget,
          ],
        ),
      );
}
