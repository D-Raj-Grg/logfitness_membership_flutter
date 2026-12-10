import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_membership_flutter/data/attendance_calendar/attendance_calendar_repository.dart';
import 'package:logfitness_membership_flutter/domain/format/plain_date.dart';
import 'package:logfitness_membership_flutter/features/welcome/open_now.dart';

/// The gym's holidays (plain date to name) around [today], keyed by it so the
/// answer is read again when the day changes.
///
/// Members cannot read the holiday table; `my_attendance_calendar` puts the
/// holiday's name on every such day of a month, future ones included (their
/// status stays `none` until they have passed). Reads every month the opening
/// search can reach; any failure is an error, never "no holidays".
final gymHolidaysProvider = FutureProvider.autoDispose
    .family<Map<DateTime, String>, DateTime>(
      retry: (int count, Object error) => null,
      (ref, DateTime today) async {
        final AttendanceCalendarRepository repository = ref.watch(
          attendanceCalendarRepositoryProvider,
        );
        final Set<YearMonth> months = <YearMonth>{
          YearMonth.of(today),
          YearMonth.of(today.add(const Duration(days: kOpeningSearchDays))),
        };
        final Map<DateTime, String> holidays = <DateTime, String>{};
        for (final YearMonth month in months) {
          for (final AttendanceDay day in (await repository.month(
            month,
          )).days) {
            final String? name = day.label;
            if (name != null) {
              holidays[plainDate(day.date)] = name;
            }
          }
        }
        return holidays;
      },
    );
