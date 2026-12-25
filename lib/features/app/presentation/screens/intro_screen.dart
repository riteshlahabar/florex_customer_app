import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_logo.dart';
import '../../../../core/presentation/widgets/phone_frame.dart';
import '../../../../core/presentation/widgets/remote_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/intro_slide.dart';

/// The introductory screens of a first start: swipe or Next, or Skip.
class IntroScreen extends StatefulWidget {
  const IntroScreen({required this.slides, required this.onFinished, super.key});

  final List<IntroSlide> slides;
  final VoidCallback onFinished;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pages = PageController();
  int _index = 0;

  bool get _isLast => _index == widget.slides.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) return widget.onFinished();
    _pages.nextPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) => PhoneFrame(
    child: Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppDimens.gutter, AppDimens.gapSm, AppDimens.gapSm, 0),
              child: Row(
                children: [
                  const FlorexLogo(),
                  const Spacer(),
                  LinkButton(label: 'Skip', onPressed: widget.onFinished),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (index) => setState(() => _index = index),
                children: [for (final slide in widget.slides) _Slide(slide: slide)],
              ),
            ),
            _Dots(count: widget.slides.length, index: _index),
            Padding(
              padding: const EdgeInsets.all(AppDimens.gutter),
              child: SizedBox(
                width: double.infinity,
                child: PrimaryButton(label: _isLast ? 'GET STARTED' : 'NEXT', onPressed: _next),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Slide extends StatelessWidget {
  const _Slide({required this.slide});

  final IntroSlide slide;

  /// Scrolls, so a long text or a large text size is never cut off.
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppDimens.gutter),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (slide.imageUrl != null) ...[
          SquarePhoto(url: slide.imageUrl, radius: AppDimens.radiusLg),
          const SizedBox(height: AppDimens.gapXl),
        ],
        Text(slide.title, style: AppText.h1),
        if (slide.text case final text?) ...[const SizedBox(height: AppDimens.gapMd), Text(text, style: AppText.body)],
      ],
    ),
  );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Screen ${index + 1} of $count',
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var dot = 0; dot < count; dot++)
          Container(
            width: dot == index ? 20 : 7,
            height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: dot == index ? AppColors.plum : AppColors.lineWarm,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    ),
  );
}
