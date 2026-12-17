import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/content_models.dart' as content;
import '../../domain/home_section.dart';
import 'home_link.dart';

/// The 390px hero: a photograph, a dark wash, white copy over it and a
/// "01 / 03" counter. Swipeable when admin has configured more than one banner.
class HomeHeroSection extends StatefulWidget {
  const HomeHeroSection({required this.section, super.key});

  final HeroSliderSection section;

  @override
  State<HomeHeroSection> createState() => _HomeHeroSectionState();
}

class _HomeHeroSectionState extends State<HomeHeroSection> {
  final _controller = PageController();
  int _index = 0;

  List<content.Banner> get _banners => widget.section.banners;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_banners.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 390,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimens.radiusXs),
        child: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: _banners.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => _Slide(banner: _banners[i]),
            ),
            if (_banners.length > 1)
              Positioned(
                right: 17,
                top: 17,
                child: Text(
                  '${_two(_index + 1)} / ${_two(_banners.length)}',
                  style: AppText.micro.copyWith(color: AppColors.card, letterSpacing: 1.35),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}

class _Slide extends StatelessWidget {
  const _Slide({required this.banner});

  final content.Banner banner;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          RemoteImage(
            url: banner.image,
            alignment: const Alignment(0.1, 0),
            semanticLabel: banner.title,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.photoScrim),
            child: SizedBox.expand(),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 25,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (banner.subtitle case final String line)
                  Text(
                    line.toUpperCase(),
                    style: AppText.kicker.copyWith(color: const Color(0xFFF5D7E3)),
                  ),
                if (banner.title case final String title) ...[
                  const SizedBox(height: 10),
                  Text(title, style: AppText.hero),
                ],
                if (banner.ctaText case final String label) ...[
                  const SizedBox(height: 17),
                  HomeLink(label: label, link: banner.ctaLink, isOnPhoto: true),
                ],
              ],
            ),
          ),
        ],
      );
}
