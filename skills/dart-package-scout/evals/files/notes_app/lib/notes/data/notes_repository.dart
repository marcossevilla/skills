import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:notes_app/notes/data/note.dart';

class NotesRepository {
  NotesRepository({required http.Client client, required Uri baseUrl})
    : _client = client,
      _baseUrl = baseUrl;

  final http.Client _client;
  final Uri _baseUrl;

  Future<List<Note>> fetchNotes() async {
    var attempt = 0;
    while (true) {
      try {
        final response = await _client.get(_baseUrl.resolve('notes'));
        final body = jsonDecode(response.body) as List<Object?>;
        return body
            .map((json) => Note.fromJson(json! as Map<String, dynamic>))
            .toList();
      } on SocketException {
        attempt++;
        if (attempt >= 3) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 200 * attempt));
      }
    }
  }

  Map<String, List<Note>> notesByFolder(List<Note> notes) {
    final result = <String, List<Note>>{};
    for (final note in notes) {
      if (!result.containsKey(note.folder)) {
        result[note.folder] = [];
      }
      result[note.folder]!.add(note);
    }
    return result;
  }

  Note? findById(List<Note> notes, String id) {
    try {
      return notes.firstWhere((note) => note.id == id);
    } on StateError {
      return null;
    }
  }

  List<Note> recentlyEdited(List<Note> notes) {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return notes.where((note) => note.updatedAt.isAfter(cutoff)).toList();
  }
}
