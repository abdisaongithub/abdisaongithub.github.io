import 'package:flutter_portfolio_app/core/design/scroll_fx.dart';
import 'package:flutter_portfolio_app/features/landing/widgets/constellation_3d.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Explode3D', () {
    testWidgets('renders its child without a ScrollStage ancestor', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Explode3D(child: Text('card'))),
        ),
      );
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
                  Explode3D(index: 1, child: Text('card')),
                  SizedBox(height: 2000),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('card'), findsOneWidget);
    });

    testWidgets('renders flat when reduce-motion is on', (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(body: Explode3D(child: Text('card'))),
          ),
        ),
      );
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

  group('Constellation3D', () {
    testWidgets('mounts and disposes without error', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScrollStage(
              controller: controller,
              child: const SizedBox(
                width: 800,
                height: 600,
                child: Constellation3D(),
              ),
            ),
          ),
        ),
      );
      // The idle spin repeats forever, so advance a couple of frames rather
      // than settling.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byType(Constellation3D), findsOneWidget);
    });
  });
}
