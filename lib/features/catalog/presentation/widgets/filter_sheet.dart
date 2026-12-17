import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../catalog_providers.dart';
import '../shop_filters.dart';

/// The filter sheet behind the shop's "Filters" button: colour swatches and
/// the in-stock switch. Applying is immediate - the grid is keyed by the
/// query, so it reloads as soon as a filter changes.
Future<void> showFilterSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _FilterSheet(),
    );

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(shopFiltersProvider);
    final notifier = ref.read(shopFiltersProvider.notifier);
    final colours = ref.watch(coloursProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimens.gutter,
          AppDimens.gapLg,
          AppDimens.gutter,
          AppDimens.gapLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Filter flowers', style: AppText.h3),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: 'Close',
                ),
              ],
            ),
            const SizedBox(height: AppDimens.gapSm),
            Text('COLOUR', style: AppText.nano.copyWith(letterSpacing: 1.3)),
            const SizedBox(height: AppDimens.gapSm),
            switch (colours) {
              AsyncData(:final value) when value.isEmpty =>
                Text('No colour filters are set up yet.', style: AppText.micro),
              AsyncData(:final value) => Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final colour in value)
                      FilterChip(
                        label: Text(colour.name),
                        selected: filters.colourIds.contains(colour.id),
                        onSelected: (_) => notifier.toggleColour(colour.id),
                        avatar: _Swatch(hex: colour.hex),
                      ),
                  ],
                ),
              AsyncError() => Text('Colours could not be loaded.', style: AppText.micro),
              _ => const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppDimens.gapSm),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
            },
            const SizedBox(height: AppDimens.gapLg),
            SwitchListTile.adaptive(
              value: filters.availableOnly,
              onChanged: notifier.setAvailableOnly,
              contentPadding: EdgeInsets.zero,
              title: Text(
                'In stock only',
                style: AppText.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
              ),
              subtitle: Text('Hide flowers that cannot be delivered now.', style: AppText.micro),
            ),
            const SizedBox(height: AppDimens.gapMd),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'Clear all',
                    height: AppDimens.buttonHeightSm,
                    onPressed: () {
                      notifier.clear();
                      Navigator.of(context).pop();
                    },
                  ),
                ),
                const SizedBox(width: AppDimens.gapSm),
                Expanded(
                  child: PrimaryButton(
                    label: 'Show flowers',
                    height: AppDimens.buttonHeightSm,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({this.hex});

  final String? hex;

  @override
  Widget build(BuildContext context) {
    final colour = _parse(hex);
    if (colour == null) return const SizedBox.shrink();
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: colour,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.lineWarm),
      ),
    );
  }

  /// `#rrggbb` from admin, ignored if it is anything else.
  static Color? _parse(String? hex) {
    final value = hex?.replaceFirst('#', '').trim();
    if (value == null || value.length != 6) return null;
    final parsed = int.tryParse(value, radix: 16);
    return parsed == null ? null : Color(0xFF000000 | parsed);
  }
}
