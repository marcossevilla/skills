import 'package:equatable/equatable.dart';

class const User({required final String id, required final String email})
    extends Equatable {
  factory fromJson(Map<String, dynamic> json) {
    return User(id: json['id'] as String, email: json['email'] as String);
  }

  Map<String, dynamic> toJson() => {'id': id, 'email': email};

  @override
  List<Object?> get props => [id, email];
}
