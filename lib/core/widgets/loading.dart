import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/paged.dart';
import 'app_page.dart';

/// Shows a loaded value, and keeps showing it while it is read again.
class AsyncView<T> extends StatelessWidget {
  const AsyncView(this.value, {super.key, required this.onRetry, required this.builder});

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) => switch (value) {
        AsyncValue(:final value?) => builder(value),
        AsyncValue(:final error?) => Center(child: SingleChildScrollView(child: ErrorMessage(error, onRetry: onRetry))),
        _ => const Center(child: CircularProgressIndicator()),
      };
}

/// A list that reads the next page when the person gets near its end.
class PagedList<T> extends StatefulWidget {
  const PagedList({super.key, required this.load, required Widget Function(T item) this.itemBuilder, required this.empty, this.header = const [], this.footer, this.below, this.onRefresh})
      : groupOf = null,
        groupBuilder = null;

  /// Puts neighbours with the same [groupOf] in one widget.
  const PagedList.grouped({
    super.key,
    required this.load,
    required Object Function(T item) this.groupOf,
    required Widget Function(List<T> items) this.groupBuilder,
    required this.empty,
    this.header = const [],
    this.footer,
    this.below,
    this.onRefresh,
  }) : itemBuilder = null;

  final Future<Paged<T>> Function(int page) load;
  final Widget Function(T item)? itemBuilder;
  final Object Function(T item)? groupOf;
  final Widget Function(List<T> items)? groupBuilder;
  final Widget empty;
  final List<Widget> header;

  /// Shown after the last item, with the number of items.
  final Widget Function(int count)? footer;

  /// Right under the items. When there are too many of them for the page it stays at the bottom, always in reach.
  final Widget? below;

  /// Runs with a pull to refresh, for what the page shows next to the list.
  final VoidCallback? onRefresh;

  @override
  State<PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends State<PagedList<T>> {
  final _items = <T>[];
  int _nextPage = 1;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  /// Answers of an older reading are dropped.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _reload() async {
    widget.onRefresh?.call();
    _generation++;
    _loading = false;
    _nextPage = 1;
    _hasMore = true;
    await _loadMore(replace: true);
  }

  Future<void> _loadMore({bool replace = false}) async {
    if (_loading || !_hasMore) return;
    final generation = _generation;
    _loading = true;
    _error = null;
    try {
      final page = await widget.load(_nextPage);
      if (!mounted || generation != _generation) return;
      setState(() {
        if (replace) _items.clear();
        _items.addAll(page.items);
        _hasMore = page.hasMore;
        _nextPage++;
      });
    } on Object catch (error) {
      if (mounted && generation == _generation) setState(() => _error = error);
    } finally {
      if (mounted && generation == _generation) setState(() => _loading = false);
    }
  }

  List<List<T>> get _groups {
    final groupOf = widget.groupOf!;
    final groups = <List<T>>[];
    for (final item in _items) {
      groups.isNotEmpty && groupOf(groups.last.first) == groupOf(item) ? groups.last.add(item) : groups.add([item]);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final groups = widget.groupOf == null ? null : _groups;
    final count = groups?.length ?? _items.length;
    final below = widget.below;
    final list = RefreshIndicator(
        onRefresh: _reload,
        child: ListView.separated(
          shrinkWrap: below != null,
          padding: EdgeInsets.fromLTRB(16, 8, 16, below == null ? 24 : 0),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: widget.header.length + count + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index < widget.header.length) return widget.header[index];
            final position = index - widget.header.length;
            if (position < count) return groups == null ? widget.itemBuilder!(_items[position]) : widget.groupBuilder!(groups[position]);
            if (_error case final error?) return ErrorMessage(error, onRetry: () => setState(_loadMore));
            if (_hasMore) {
              WidgetsBinding.instance.addPostFrameCallback((_) => _loadMore());
              return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
            }
            return _items.isEmpty ? widget.empty : widget.footer?.call(_items.length) ?? const SizedBox.shrink();
          },
        ),
      );
    if (below == null) return list;
    return Column(children: [Flexible(child: list), Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: below)]);
  }
}
