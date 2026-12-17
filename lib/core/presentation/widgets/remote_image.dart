import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// A product/category photograph from the API.
///
/// Shows the design's blush placeholder while loading and a flower mark if the
/// URL is missing or fails, so the grid never collapses or flashes grey.
class RemoteImage extends StatelessWidget {
  const RemoteImage({
    required this.url,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.semanticLabel,
    super.key,
  });

  final String? url;
  final BoxFit fit;
  final Alignment alignment;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final source = url;
    if (source == null || source.isEmpty) return const _Placeholder();

    return Image.network(
      source,
      fit: fit,
      alignment: alignment,
      semanticLabel: semanticLabel,
      loadingBuilder: (_, child, progress) =>
          progress == null ? child : const _Placeholder(),
      errorBuilder: (_, _, _) => const _Placeholder(),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: AppColors.imagePlaceholder,
        child: Center(
          child: Icon(Icons.local_florist_outlined, color: AppColors.rose, size: 28),
        ),
      );
}

/// A square photo with the design's rounded corner, for a grid cell.
class SquarePhoto extends StatelessWidget {
  const SquarePhoto({
    required this.url,
    this.aspectRatio = 1,
    this.radius = 0,
    this.semanticLabel,
    super.key,
  });

  final String? url;
  final double aspectRatio;
  final double radius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: RemoteImage(url: url, semanticLabel: semanticLabel),
        ),
      );
}
