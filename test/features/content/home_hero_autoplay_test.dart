import 'package:customer_florex_app/features/content/domain/home_section.dart';
import 'package:customer_florex_app/features/content/presentation/widgets/home_hero_section.dart';
import 'package:customer_florex_app/features/content/presentation/widgets/home_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The home banner advances by itself every `seconds_per_slide` from the
/// server, and only when that makes sense.
void main() {
  HeroSliderSection section({int slides = 3, Object? seconds = 4}) => HomeSection.fromJson({
        'id': 1,
        'type': 'hero_slider',
        'title': 'Section title',
        'subtitle': 'Section subtitle',
        'config': {'seconds_per_slide': ?seconds},
        'items': [
          for (var i = 1; i <= slides; i++)
            {
              'id': i,
              'title': i == 2 ? null : 'Slide $i',
              'subtitle': null,
              'image': null,
              'cta_text': 'Go $i',
              'cta_link': '/product/rose-$i',
            },
        ],
      }) as HeroSliderSection;

  Future<void> pump(WidgetTester tester, HeroSliderSection hero, {bool reduceMotion = false}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Scaffold(body: HomeHeroSection(section: hero)),
        ),
      ),
    );
  }

  test('seconds_per_slide is read from the section config', () {
    expect(section().slideInterval, const Duration(seconds: 4));
    expect(section(seconds: '6').slideInterval, const Duration(seconds: 6));
    expect(section(seconds: 0).slideInterval, isNull);
    expect(section(seconds: null).slideInterval, isNull);
  });

  testWidgets('advances after seconds_per_slide and loops to the first', (tester) async {
    await pump(tester, section());
    expect(find.text('01 / 03'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('01 / 03'), findsOneWidget, reason: 'not yet');

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('02 / 03'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('03 / 03'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('01 / 03'), findsOneWidget, reason: 'loops after the last');
  });

  testWidgets('a swipe restarts the wait', (tester) async {
    await pump(tester, section());
    await tester.pump(const Duration(seconds: 3));

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('02 / 03'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('02 / 03'), findsOneWidget, reason: 'the old timer would have fired here');

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('03 / 03'), findsOneWidget);
  });

  testWidgets('no autoplay with one slide', (tester) async {
    await pump(tester, section(slides: 1));
    await tester.pump(const Duration(seconds: 20));
    expect(find.text('Slide 1'), findsOneWidget);
  });

  testWidgets('no autoplay when seconds_per_slide is 0 or missing', (tester) async {
    for (final seconds in [0, null]) {
      await pump(tester, section(seconds: seconds));
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(find.text('01 / 03'), findsOneWidget);
    }
  });

  testWidgets('no autoplay when the system asks for reduced motion', (tester) async {
    await pump(tester, section(), reduceMotion: true);
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('01 / 03'), findsOneWidget);
  });

  testWidgets('the timer is cancelled on dispose', (tester) async {
    await pump(tester, section());
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    // A live periodic timer here would fail the test ("A Timer is still pending").
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('each slide shows its own copy and link, falling back to the section', (tester) async {
    await pump(tester, section());
    expect(find.text('Slide 1'), findsOneWidget);
    expect(find.text('GO 1'), findsOneWidget);
    expect(find.text('SECTION SUBTITLE'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Section title'), findsOneWidget, reason: 'slide 2 has no title of its own');
    expect(find.text('GO 2'), findsOneWidget);
  });

  test('banner links to a product or a category open inside the app', () {
    expect(resolveContentLink('/product/red-roses'), '/product/red-roses');
    expect(resolveContentLink('/category/roses'), '/shop?category=roses');
  });
}
