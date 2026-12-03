import 'package:flutter/foundation.dart';

/// One page of results plus whether the catalogued source has another page.
@immutable
class PagedResult<T> {
  const PagedResult({required this.items, required this.hasNextPage});

  const PagedResult.empty() : items = const [], hasNextPage = false;

  final List<T> items;
  final bool hasNextPage;

  bool get isEmpty => items.isEmpty;

  PagedResult<R> map<R>(R Function(T item) convert) => PagedResult<R>(
    items: items.map(convert).toList(growable: false),
    hasNextPage: hasNextPage,
  );

  @override
  bool operator ==(Object other) =>
      other is PagedResult<T> &&
      listEquals(other.items, items) &&
      other.hasNextPage == hasNextPage;

  @override
  int get hashCode => Object.hash(Object.hashAll(items), hasNextPage);
}
