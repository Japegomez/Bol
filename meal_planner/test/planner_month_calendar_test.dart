import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:meal_planner/core/utils/date_utils.dart';
import 'package:meal_planner/features/planner/data/planner_repository.dart';
import 'package:meal_planner/features/planner/presentation/planner_provider.dart';
import 'package:meal_planner/features/planner/presentation/widgets/planner_month_picker_sheet.dart';
import 'package:meal_planner/l10n/app_localizations.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
    await initializeDateFormatting('en');
  });

  group('buildMonthCalendarWeeks', () {
    test('builds Monday-first grid for December 2026', () {
      // Dec 1, 2026 is Tuesday (weekday = 2), 31 days.
      final weeks = buildMonthCalendarWeeks(2026, 12);
      expect(weeks, hasLength(5));
      for (final week in weeks) {
        expect(week, hasLength(7));
      }
      expect(weeks.first[0], isNull);
      expect(weeks.first[1], DateTime(2026, 12, 1));
      expect(weeks.last[3], DateTime(2026, 12, 31));
      expect(weeks.last[4], isNull);
    });

    test('handles February in leap and non-leap years', () {
      // Feb 2024: leap year (29 days), starts Thursday (weekday = 4).
      final leap = buildMonthCalendarWeeks(2024, 2);
      final leapDays = leap.expand((w) => w).whereType<DateTime>().toList();
      expect(leapDays, hasLength(29));
      expect(leapDays.last, DateTime(2024, 2, 29));

      // Feb 2026: non-leap (28 days), starts Sunday (weekday = 7) -> 5 rows.
      final nonLeap = buildMonthCalendarWeeks(2026, 2);
      final nonLeapDays = nonLeap
          .expand((w) => w)
          .whereType<DateTime>()
          .toList();
      expect(nonLeapDays, hasLength(28));
      expect(nonLeap.first[6], DateTime(2026, 2, 1));
    });
  });

  group('extractPlannedDatesFromPlanRows', () {
    test(
      'extracts only dates inside the target month across week boundaries',
      () {
        final rows = <Map<String, dynamic>>[
          {
            'week_start': '2026-11-30',
            'plan_slots': [
              {'day_of_week': 1}, // Nov 30 (excluded)
              {'day_of_week': 2}, // Dec 1 (included)
              {'day_of_week': 2}, // duplicate slot same day
            ],
          },
          {
            'week_start': '2026-12-07',
            'plan_slots': [
              {'day_of_week': 4}, // Dec 10 (included)
            ],
          },
          {
            'week_start': '2026-12-28',
            'plan_slots': [
              {'day_of_week': 4}, // Dec 31 (included)
              {'day_of_week': 5}, // Jan 1 2027 (excluded)
            ],
          },
        ];

        final dates = extractPlannedDatesFromPlanRows(
          rows,
          year: 2026,
          month: 12,
        );
        expect(dates, {
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 10),
          DateTime(2026, 12, 31),
        });
      },
    );

    test('ignores plans with empty slots', () {
      final dates = extractPlannedDatesFromPlanRows(
        [
          {'week_start': '2026-12-07', 'plan_slots': <dynamic>[]},
        ],
        year: 2026,
        month: 12,
      );
      expect(dates, isEmpty);
    });
  });

  group('showPlannerMonthPickerSheet', () {
    testWidgets('highlights planned days and returns ISO week start on tap', (
      tester,
    ) async {
      DateTime? pickedWeek;
      final decPlanned = {DateTime(2026, 12, 10), DateTime(2026, 12, 18)};
      final janPlanned = {DateTime(2027, 1, 5)};

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            plannedDatesForMonthProvider.overrideWith((ref, month) async {
              if (month == DateTime(2026, 12, 1)) return decPlanned;
              if (month == DateTime(2027, 1, 1)) return janPlanned;
              return const {};
            }),
          ],
          child: MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      pickedWeek = await showPlannerMonthPickerSheet(
                        context: context,
                        selectedWeekStart: DateTime(2026, 12, 7),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Diciembre 2026'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('18'), findsOneWidget);

      // Move to January 2027 and tap Jan 5 (Tuesday) -> week starts Mon Jan 4.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('Enero 2027'), findsOneWidget);

      await tester.tap(find.text('5'));
      await tester.pumpAndSettle();

      expect(pickedWeek, DateTime(2027, 1, 4));
    });

    testWidgets(
      'keeps constant height and fixed chevron positions across 4-, 5-, and 6-week months',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              plannedDatesForMonthProvider.overrideWith(
                (ref, month) async => const {},
              ),
            ],
            child: MaterialApp(
              locale: const Locale('es'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        showPlannerMonthPickerSheet(
                          context: context,
                          selectedWeekStart: DateTime(2026, 12, 7),
                        );
                      },
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        // Dec 2026: 5 weeks
        expect(find.text('Diciembre 2026'), findsOneWidget);
        final decPrevRect = tester.getRect(find.byIcon(Icons.chevron_left));
        final decNextRect = tester.getRect(find.byIcon(Icons.chevron_right));

        // Go back to Nov 2026: 6 weeks
        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();
        expect(find.text('Noviembre 2026'), findsOneWidget);
        expect(tester.getRect(find.byIcon(Icons.chevron_left)), decPrevRect);
        expect(tester.getRect(find.byIcon(Icons.chevron_right)), decNextRect);

        // Advance to Feb 2027: 4 weeks (Nov -> Dec -> Jan -> Feb)
        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byIcon(Icons.chevron_right));
          await tester.pumpAndSettle();
        }
        expect(find.text('Febrero 2027'), findsOneWidget);
        expect(tester.getRect(find.byIcon(Icons.chevron_left)), decPrevRect);
        expect(tester.getRect(find.byIcon(Icons.chevron_right)), decNextRect);
      },
    );
  });
}
