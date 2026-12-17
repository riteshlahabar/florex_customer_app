import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/address.dart';

/// One saved address.
///
/// With [isSelected] and [onSelect] it is a radio row for choosing a delivery
/// address; without them it is a plain card for the address book.
class AddressCard extends StatelessWidget {
  const AddressCard({
    required this.address,
    this.isSelected,
    this.onSelect,
    this.onEdit,
    this.onDelete,
    this.onMakeDefault,
    super.key,
  });

  final Address address;
  final bool? isSelected;
  final VoidCallback? onSelect;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onMakeDefault;

  @override
  Widget build(BuildContext context) {
    final selected = isSelected ?? false;

    return InkWell(
      onTap: onSelect,
      child: Container(
        padding: const EdgeInsets.fromLTRB(11, 13, 11, 13),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFFAFD) : AppColors.card,
          border: Border.all(
            color: selected ? AppColors.plum : const Color(0xFFF0E4EA),
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSelected != null)
              Padding(
                padding: const EdgeInsets.only(right: 10, top: 2),
                child: Icon(
                  selected ? Icons.radio_button_checked : Icons.radio_button_off,
                  size: 17,
                  color: selected ? AppColors.plum : AppColors.lineWarm,
                ),
              ),
            Expanded(child: _Details(address: address)),
            _Actions(onEdit: onEdit, onDelete: onDelete, onMakeDefault: onMakeDefault, address: address),
          ],
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.address});

  final Address address;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                address.label ?? 'Delivery address',
                style: AppText.caption.copyWith(
                  color: AppColors.plum,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (address.isDefault)
                const Padding(
                  padding: EdgeInsets.only(left: 7),
                  child: StatusPill(
                    label: 'Default',
                    foreground: AppColors.accent,
                    background: Color(0xFFF8E7EF),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            [
              address.recipientName,
              address.fullAddress,
              if (address.landmark case final String landmark) landmark,
              '${address.area}, Nashik, Maharashtra – ${address.pincode}',
            ].join('\n'),
            style: AppText.micro.copyWith(color: const Color(0xFF7E737B)),
          ),
          const SizedBox(height: 5),
          Text(
            'Mobile: ${address.recipientPhone}',
            style: AppText.micro.copyWith(color: const Color(0xFF62545E)),
          ),
        ],
      );
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.address,
    required this.onEdit,
    required this.onDelete,
    required this.onMakeDefault,
  });

  final Address address;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onMakeDefault;

  @override
  Widget build(BuildContext context) {
    final hasMenu = onDelete != null || (onMakeDefault != null && !address.isDefault);
    if (onEdit == null && !hasMenu) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (onEdit case final VoidCallback edit)
          TextButton(
            onPressed: edit,
            child: Text(
              'EDIT',
              style: AppText.nano.copyWith(color: AppColors.plum, letterSpacing: 0.5),
            ),
          ),
        if (hasMenu)
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, size: 17, color: AppColors.muted),
            tooltip: 'More',
            onSelected: (value) => value == 'default' ? onMakeDefault?.call() : onDelete?.call(),
            itemBuilder: (_) => [
              if (onMakeDefault != null && !address.isDefault)
                PopupMenuItem(
                  value: 'default',
                  child: Text('Set as default', style: AppText.caption),
                ),
              if (onDelete != null)
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    'Delete address',
                    style: AppText.caption.copyWith(color: AppColors.danger),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
