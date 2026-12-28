import 'json.dart';

class Paged<T> {
  const Paged(this.items, this.page, this.totalCount, this.pageSize);

  factory Paged.fromJson(Json json, T Function(Json) read) =>
      Paged(json.list('items', read), json.integer('page'), json.integer('totalCount'), json.integer('pageSize'));

  final List<T> items;
  final int page;
  final int pageSize;
  final int totalCount;

  bool get hasMore => page * pageSize < totalCount;
}
