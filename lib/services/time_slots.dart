import 'package:flutter/material.dart';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String formatClock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour >= 12 ? 'PM' : 'AM'}';
}

String formatDay(DateTime t) =>
    '${_days[t.weekday - 1]} ${t.day} ${_months[t.month - 1]}';

/// A slot carries its date, so it still means the same thing tomorrow.
String formatSlot(DateTime t) => '${formatDay(t)}, ${formatClock(t)}';

/// The next few sensible meeting times, never in the past.
List<DateTime> upcomingTimes([DateTime? from]) {
  final now = from ?? DateTime.now();
  final earliest = now.add(const Duration(minutes: 30));
  return [
    for (var day = 0; day < 3; day++)
      for (final (hour, minute) in const [(11, 0), (13, 0), (16, 30), (18, 0)])
        DateTime(now.year, now.month, now.day + day, hour, minute),
  ].where((t) => t.isAfter(earliest)).take(5).toList();
}

List<String> upcomingSlots([DateTime? from]) =>
    upcomingTimes(from).map(formatSlot).toList();

/// Lets the person choose any time in the next 30 days. Null when cancelled.
Future<DateTime?> pickSlot(BuildContext context) async {
  final now = DateTime.now();
  final day = await showDatePicker(
    context: context,
    initialDate: now,
    firstDate: now,
    lastDate: now.add(const Duration(days: 30)),
  );
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
  );
  if (time == null || !context.mounted) return null;
  final slot = DateTime(day.year, day.month, day.day, time.hour, time.minute);
  if (slot.isBefore(DateTime.now())) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Choose a time that has not passed')),
    );
    return null;
  }
  return slot;
}
