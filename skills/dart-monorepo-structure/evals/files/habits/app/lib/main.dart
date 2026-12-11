import 'package:flutter/widgets.dart';
import 'package:habit_dates/habit_dates.dart';
import 'package:habit_repository/habit_repository.dart';
import 'package:onboarding_flow/onboarding_flow.dart';

void main() {
  final repository = HabitRepository();
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        '${onboardingTitle()} ${repository.streak()} ${dayLabel(DateTime(2026))}',
      ),
    ),
  );
}
