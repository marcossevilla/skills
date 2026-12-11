import 'package:equatable/equatable.dart';

class const Store({
  required final String id,
  required final String name,
  required final double lat,
  required final double lng,
}) extends Equatable {
  Store copyWith({String? id, String? name, double? lat, double? lng}) {
    return Store(
      id: id ?? this.id,
      name: name ?? this.name,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
    );
  }

  @override
  List<Object?> get props => [id, name, lat, lng];
}
