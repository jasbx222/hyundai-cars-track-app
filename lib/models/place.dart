import '../core/api/json.dart';

class Place {
  const Place(this.id, this.name);

  factory Place.fromJson(Json json) => Place(json.str('id'), json.str('name'));

  final String id;
  final String name;

  @override
  bool operator ==(Object other) => other is Place && other.id == id;
  @override
  int get hashCode => id.hashCode;
}
