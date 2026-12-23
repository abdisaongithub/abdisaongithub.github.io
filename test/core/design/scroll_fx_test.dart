import 'package:flutter/material.dart';
import 'package:flutter_portfolio_app/core/design/scroll_fx.dart';
import 'package:flutter_portfolio_app/features/landing/widgets/particle_field.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScrollReveal', () {
    testWidgets('renders its child without a ScrollStage ancestor', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ScrollReveal(child: Text('card'))),
        ),
      );
      await tester.pump();
      expect(find.text('card'), findsOneWidget);
    });

    testWidgets('renders its child inside a ScrollStage', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScrollStage(
              controller: controller,
              child: ListView(
                controller: controller,
                children: const [
                  SizedBox(height: 100),
                  ScrollReveal(index: 1, child: Text('card')),
                  SizedBox(height: 2000),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('card'), findsOneWidget);
    });

    testWidgets('renders flat when reduce-motion is on', (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(body: ScrollReveal(child: Text('card'))),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('card'), findsOneWidget);
    });
  });

  group('Tilt3D', () {
    testWidgets('renders its child', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Tilt3D(child: Text('tile')))),
      );
      expect(find.text('tile'), findsOneWidget);
    });
  });

  group('CountUp', () {
    testWidgets('settles on its final value', (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: CountUp(value: 42, style: TextStyle(fontSize: 20)),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('42'), findsOneWidget);
    });
  });

  group('Marquee', () {
    testWidgets('mounts its children', (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                height: 60,
                child: Marquee(children: [Text('one'), Text('two')]),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('one'), findsWidgets);
    });
  });

  group('ParticleField', () {
    testWidgets('mounts and disposes without error', (tester) async {
      final controller = ScrollController();
      final pointer = ValueNotifier<Offset?>(const Offset(0.5, 0.5));
      addTearDown(controller.dispose);
      addTearDown(pointer.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScrollStage(
              controller: controller,
              child: SizedBox(
                width: 800,
                height: 600,
                child: ParticleField(pointer: pointer),
              ),
            ),
          ),
        ),
      );
      // The field animates continuously, so advance a couple of frames rather
      // than settling.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byType(ParticleField), findsOneWidget);
    });
  });
}
