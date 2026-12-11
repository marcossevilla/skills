String dayLabel(DateTime day) => '${day.year}-${day.month}-${day.day}';

bool isSameDay(DateTime day) {
  final today = DateTime.now();
  return day.year == today.year &&
      day.month == today.month &&
      day.day == today.day;
}
