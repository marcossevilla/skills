import 'package:habit_dates/habit_dates.dart';
import 'package:meta/meta.dart';

@immutable
class HabitRepository {
  HabitRepository();

  final List<DateTime> _days = [];

  int streak() => _days.where(isSameDay).length;
}
