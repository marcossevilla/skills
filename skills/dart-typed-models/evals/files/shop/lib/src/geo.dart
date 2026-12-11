import 'package:shop/src/store.dart';

typedef Stores = List<Store>;

typedef StoreFilter = bool Function(Store store);

typedef StoreDistance = (Store store, double km);

(double, double) centerOf(Stores stores) {
  var lat = 0.0;
  var lng = 0.0;
  for (final store in stores) {
    lat += store.lat;
    lng += store.lng;
  }
  return (lat / stores.length, lng / stores.length);
}

List<StoreDistance> nearest(Stores stores, StoreFilter filter) {
  final (lat, lng) = centerOf(stores);
  return [
    for (final store in stores.where(filter))
      (store, (store.lat - lat).abs() + (store.lng - lng).abs()),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
}
