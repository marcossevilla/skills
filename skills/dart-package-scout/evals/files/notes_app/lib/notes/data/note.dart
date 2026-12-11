import 'package:equatable/equatable.dart';

class Note extends Equatable {
  const Note({
    required this.id,
    required this.folder,
    required this.title,
    required this.updatedAt,
  });

  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'] as String,
    folder: json['folder'] as String,
    title: json['title'] as String,
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  final String id;
  final String folder;
  final String title;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [id, folder, title, updatedAt];
}
