import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';

/// A list loaded a page at a time. Page 1 replaces the list; later pages add to it.
/// A newer reload wins over an older answer that arrives late.
class Paged<T> extends ChangeNotifier {
  Paged(this._fetch, {this.idOf});

  /// Returns the page's items and the total number that match.
  final Future<(List<T>, int)> Function(int page) _fetch;
  final Object Function(T)? idOf;

  List<T> items = [];
  int total = 0;
  int _page = 0;
  bool loading = false;
  String? error;
  int _request = 0;
  bool _disposed = false;

  bool get hasMore => items.length < total;
  bool get firstLoad => loading && _page == 0;

  Future<void> reload() async {
    _page = 0;
    items = [];
    total = 0;
    error = null;
    await _load(1);
  }

  Future<void> more() async {
    if (loading || !hasMore || error != null) return;
    await _load(_page + 1);
  }

  Future<void> _load(int page) async {
    final request = ++_request;
    loading = true;
    _notify();
    try {
      final (pageItems, pageTotal) = await _fetch(page);
      if (request != _request) return;
      if (page == 1) {
        items = pageItems;
      } else {
        final seen = idOf == null ? <Object>{} : items.map(idOf!).toSet();
        items = [...items, ...pageItems.where((i) => idOf == null || !seen.contains(idOf!(i)))];
      }
      // An empty later page means the count was out of date; stop asking.
      total = pageItems.isEmpty && page > 1 ? items.length : pageTotal;
      _page = page;
      error = null;
    } on ApiException catch (e) {
      if (request == _request) error = e.message;
    } catch (_) {
      if (request == _request) error = 'Something went wrong. Please try again.';
    } finally {
      if (request == _request) {
        loading = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
