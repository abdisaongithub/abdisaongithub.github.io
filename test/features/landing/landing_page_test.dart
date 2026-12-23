import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_portfolio_app/features/guide/guide_cubit.dart';
import 'package:flutter_portfolio_app/features/landing/landing_page.dart';
import 'package:flutter_portfolio_app/features/landing/sections/opening_section.dart';
import 'package:flutter_portfolio_app/features/landing/solid/project_models.dart';
import 'package:flutter_portfolio_app/features/os_mode/cubit/os_mode_cubit.dart';
import 'package:flutter_portfolio_app/features/os_mode/os_mode.dart';
import 'package:flutter_portfolio_app/features/projects/project.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/test_harness.dart';

void main() {
  // The default test font is one square per glyph, far wider than the
  // condensed face this page is set in, so overflows would be meaningless.
  setUpAll(() async {
    final loader = FontLoader('RobotoCondensed');
    for (final weight in ['regular', 'bold']) {
      final bytes =
          File('assets/fonts/RobotoCondensed-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  Future<OSModeCubit> pumpLanding(
    WidgetTester tester,
    Size size, {
    bool still = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final os = OSModeCubit(detect: () => detectedIs(OSMode.windows));
    addTearDown(os.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: os),
          BlocProvider(create: (_) => GuideCubit()),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: still),
            child: child!,
          ),
          home: const LandingPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 16));
    return os;
  }

  ScrollController scrollOf(WidgetTester tester) => tester
      .widget<SingleChildScrollView>(find.byType(SingleChildScrollView).first)
      .controller!;

  Future<void> settleAt(WidgetTester tester, double offset) async {
    scrollOf(tester).jumpTo(offset);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  for (final size in const [
    Size(1920, 1080),
    Size(1280, 640),
    Size(900, 700),
    Size(390, 844),
    Size(320, 568),
  ]) {
    for (final still in [false, true]) {
      testWidgets(
          'scrolls end to end at $size without errors'
          '${still ? ' (reduced motion)' : ''}', (tester) async {
        await pumpLanding(tester, size, still: still);
        final max = scrollOf(tester).position.maxScrollExtent;
        for (var y = 0.0; y < max; y += size.height * 0.4) {
          await settleAt(tester, y);
          expect(tester.takeException(), isNull, reason: 'at $y');
        }
      });
    }
  }

  testWidgets('each layer gets its turn', (tester) async {
    await pumpLanding(tester, const Size(1376, 745));
    for (final (i, layer) in kStackLayers.indexed) {
      await settleAt(tester, OpeningTimeline.layerStop(i) * 745);
      expect(find.text(layer.name), findsOneWidget);
    }
  });

  testWidgets('the rebuilt machine boots the detected OS', (tester) async {
    final os = await pumpLanding(tester, const Size(1376, 745));
    final button = find.text('Boot Windows 11');
    final scroll = scrollOf(tester);
    await settleAt(tester, scroll.position.maxScrollExtent);
    // Bring the released section back to mid-screen.
    final overshoot = 745 * 0.6 - tester.getCenter(button).dy;
    await settleAt(tester, scroll.offset - overshoot);
    await tester.tap(button);
    expect(os.state.isInOS, isTrue);
    expect(os.state.mode, OSMode.windows);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the machine keeps animating after a long jump', (tester) async {
    // Silences the nav ripple, leaving the machine's ticker as the only one.
    SharedPreferences.setMockInitialValues({GuideCubit.seenKey: true});
    addTearDown(() => SharedPreferences.setMockInitialValues({}));
    await pumpLanding(tester, const Size(1376, 745));
    await settleAt(tester, 0);
    await settleAt(tester, OpeningTimeline.layerStop(2) * 745);
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(const SizedBox());
  });

  test('every featured project has an object to show', () {
    for (final project in kFeaturedProjects) {
      expect(kProjectModels, contains(project.id));
    }
  });
}
