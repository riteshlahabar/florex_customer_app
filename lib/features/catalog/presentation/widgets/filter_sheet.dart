import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/price_access_providers.dart';
import '../catalog_providers.dart';
import '../shop_filters.dart';
import 'price_range_fields.dart';

/// The filter sheet behind the shop's "Filters" button: colour swatches and
/// the in-stock switch, which apply at once - the grid is keyed by the query,
/// so it reloads as soon as a filter changes - and, for a customer who may see
/// prices, the price range, which applies with "Show flowers".
Future<void> showFilterSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _FilterSheet(),
    );

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  final _form = GlobalKey<FlorexFormState>();
  late final PriceRangeController _prices;

  @override
  void initState() {
    super.initState();
    final filters = ref.read(shopFiltersProvider);
    _prices = PriceRangeController(minPaise: filters.minPaise, maxPaise: filters.maxPaise);
  }

  @override
  void dispose() {
    _prices.dispose();
    super.dispose();
  }

  void _show() {
    if (ref.read(priceAccessProvider).isOpen) {
      if (_form.currentState?.validateAndReveal() == false) return;
      ref
          .read(shopFiltersProvider.notifier)
          .setPriceRange(minPaise: _prices.minPaise, maxPaise: _prices.maxPaise);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final showsPrices = ref.watch(priceAccessProvider.select((access) => access.isOpen));
    final filters = ref.watch(shopFiltersProvider);
    final notifier = ref.read(shopFiltersProvider.notifier);
    final colours = ref.watch(coloursProvider);

    return SafeArea(
      // Scrolls, and keeps clear of the keyboard: the price is typed.
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppDimens.gutter,
          AppDimens.gapLg,
          AppDimens.gutter,
          AppDimens.gapLg + MediaQuery.viewInsetsOf(context).bottom,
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
            if (showsPrices) FlorexForm(key: _form, child: PriceRangeFields(controller: _prices)),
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
                    onPressed: _show,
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
