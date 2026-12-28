import '../../core/api/api_client.dart';
import '../../core/api/json.dart';
import '../../models/place.dart';

/// Warehouses and their branches, for the lists to pick from.
class PlacesApi {
  const PlacesApi(this._client);

  final ApiClient _client;

  Future<List<Place>> warehouses() async => _places(await _client.getList('lookups/warehouses'));
  Future<List<Place>> branches(String warehouseId) async => _places(await _client.getList('lookups/branches', {'warehouseId': warehouseId}));

  static List<Place> _places(List<dynamic> items) => [for (final item in items) Place.fromJson(item as Json)];
}
