import 'dart:async';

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
///
/// With more than one slide it also advances by itself every
/// `seconds_per_slide` (from the server), looping back to the first. A swipe
/// restarts the wait; it stops while the screen is hidden (another route or
/// tab on top), and never runs when the system asks for reduced motion.
class HomeHeroSection extends StatefulWidget {
  const HomeHeroSection({required this.section, super.key});

  final HeroSliderSection section;

  @override
  State<HomeHeroSection> createState() => _HomeHeroSectionState();
}

class _HomeHeroSectionState extends State<HomeHeroSection> {
  final _controller = PageController();
  int _index = 0;
  Timer? _timer;
  bool _isDragging = false;

  List<content.Banner> get _banners => widget.section.banners;

  /// Whether this slider should be moving on its own right now.
  bool get _canAutoplay {
    if (_banners.length < 2 || widget.section.slideInterval == null || _isDragging) return false;
    if (MediaQuery.disableAnimationsOf(context)) return false;
    return TickerMode.valuesOf(context).enabled;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restartTimer();
  }

  @override
  void didUpdateWidget(HomeHeroSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.section != widget.section) _restartTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = null;
    final interval = widget.section.slideInterval;
    if (interval == null || !_canAutoplay) return;
    _timer = Timer.periodic(interval, (_) => _advance());
  }

  void _advance() {
    if (!mounted || !_controller.hasClients) return;
    final next = (_index + 1) % _banners.length;
    _controller.animateToPage(next, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut);
  }

  /// A finger on the slider holds it; letting go starts a fresh wait.
  bool _onScroll(ScrollNotification notification) {
    if (notification is ScrollStartNotification && notification.dragDetails != null) {
      _isDragging = true;
      _restartTimer();
    } else if (notification is ScrollEndNotification && _isDragging) {
      _isDragging = false;
      _restartTimer();
    }
    return false;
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
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: PageView.builder(
                controller: _controller,
                itemCount: _banners.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => _Slide(banner: _banners[i], section: widget.section),
              ),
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

/// One banner. Its own title and subtitle, falling back to the section's.
class _Slide extends StatelessWidget {
  const _Slide({required this.banner, required this.section});

  final content.Banner banner;
  final HeroSliderSection section;

  @override
  Widget build(BuildContext context) {
    final subtitle = banner.subtitle ?? section.subtitle;
    final title = banner.title ?? section.title;
    return Stack(
      fit: StackFit.expand,
      children: [
        RemoteImage(
          url: banner.image,
          alignment: const Alignment(0.1, 0),
          semanticLabel: title,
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
              if (subtitle case final String line)
                Text(
                  line.toUpperCase(),
                  style: AppText.kicker.copyWith(color: const Color(0xFFF5D7E3)),
                ),
              if (title case final String title) ...[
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
}
