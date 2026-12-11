import 'package:flutter_riverpod/flutter_riverpod.dart';

class EntriesNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => const [];

  void add(String entry) => state = [...state, entry];
}

final entriesProvider = NotifierProvider<EntriesNotifier, List<String>>(
  EntriesNotifier.new,
);
