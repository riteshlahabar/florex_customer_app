import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../domain/product.dart';

/// The product photo and its thumbnail strip.
class ProductGallery extends StatefulWidget {
  const ProductGallery({required this.images, required this.name, this.tag, super.key});

  final List<ProductImage> images;
  final String name;

  /// The pink corner label ("FLOREX SIGNATURE COLLECTION" in the design).
  final String? tag;

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  int _selected = 0;

  @override
  void didUpdateWidget(ProductGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selected >= widget.images.length) _selected = 0;
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final current = images.isEmpty ? null : images[_selected];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: AspectRatio(
                aspectRatio: 1 / 1.02,
                child: RemoteImage(
                  url: current?.url,
                  semanticLabel: current?.alt.isNotEmpty ?? false ? current!.alt : widget.name,
                ),
              ),
            ),
            if (widget.tag case final String tag)
              Positioned(left: 12, top: 12, child: TagBadge(tag)),
          ],
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 65,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 9),
              itemBuilder: (_, i) => _Thumb(
                image: images[i],
                isSelected: i == _selected,
                onTap: () => setState(() => _selected = i),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.image, required this.isSelected, required this.onTap});

  final ProductImage image;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 65,
          height: 65,
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? AppColors.plum : AppColors.line,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(AppDimens.radiusSm),
          ),
          clipBehavior: Clip.antiAlias,
          child: RemoteImage(url: image.url, semanticLabel: image.alt),
        ),
      );
}
