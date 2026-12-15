import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/widgets/pull_to_refresh.dart';

void main() {
  final card = find.byKey(const ValueKey('card-0'));
  final spinner = find.byType(CircularProgressIndicator);
  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  late Completer<void> refresh;
  late int refreshes;

  setUp(() => refreshes = 0);

  Future<void> pumpList(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: PullToRefresh(
          onRefresh: () {
            refreshes++;
            return refresh.future;
          },
          child: ListView.builder(
            itemCount: 30,
            itemBuilder: (_, i) =>
                SizedBox(key: ValueKey('card-$i'), height: 100),
          ),
        ),
      ),
    ),
  );

  void expectNoOverlap(WidgetTester tester) {
    if (spinner.evaluate().isEmpty) return;
    expect(
      tester.getRect(spinner).bottom,
      lessThanOrEqualTo(tester.getRect(card).top),
    );
  }

  Future<void> pumpFrames(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expectNoOverlap(tester);
    }
  }

  Future<void> pull(WidgetTester tester, {required int steps}) async {
    final gesture = await tester.startGesture(const Offset(200, 150));
    for (var i = 0; i < steps; i++) {
      await gesture.moveBy(const Offset(0, 20));
      await pumpFrames(tester, 1);
    }
    expect(spinner, findsOneWidget);
    await gesture.up();
  }

  testWidgets('keeps the spinner above the list until the refresh ends', (
    tester,
  ) async {
    // Created here, not in setUp, so it completes in the test's fake time.
    refresh = Completer<void>();
    await pumpList(tester);
    await pull(tester, steps: 20);

    await pumpFrames(tester, 120);
    expect(refreshes, 1);
    expect(spinner, findsOneWidget);
    expect(tester.getTopLeft(card).dy, PullToRefresh.gapHeight);

    refresh.complete();
    await pumpFrames(tester, 60);
    expect(spinner, findsNothing);
    expect(tester.getTopLeft(card).dy, 0);
  }, variant: platforms);

  testWidgets('closes the gap when the pull is too short', (tester) async {
    await pumpList(tester);
    await pull(tester, steps: 3);

    await pumpFrames(tester, 120);
    expect(refreshes, 0);
    expect(spinner, findsNothing);
    expect(tester.getTopLeft(card).dy, 0);
  }, variant: platforms);

  testWidgets('can refresh again after a refresh', (tester) async {
    await pumpList(tester);
    for (var round = 1; round <= 2; round++) {
      refresh = Completer<void>();
      await pull(tester, steps: 20);
      await pumpFrames(tester, 120);
      expect(refreshes, round);
      expect(tester.getTopLeft(card).dy, PullToRefresh.gapHeight);
      refresh.complete();
      await pumpFrames(tester, 60);
      expect(tester.getTopLeft(card).dy, 0);
    }
  }, variant: platforms);
}
