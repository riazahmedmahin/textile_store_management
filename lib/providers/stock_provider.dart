import 'package:flutter/material.dart';
import '../core/database/db_helper.dart';
import '../models/stock_entry.dart';

class StockProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  final Map<int, List<StockEntry>> _entriesByProduct = {};
  final Map<int, double> _currentStock = {};
  List<StockEntry> _allEntries = [];
  Map<String, dynamic> _dashboardStats = {};
  bool _isLoading = false;

  bool get isLoading => _isLoading;
  List<StockEntry> get allEntries => _allEntries;
  Map<String, dynamic> get dashboardStats => _dashboardStats;

  List<StockEntry> getEntriesForProduct(int productId) =>
      _entriesByProduct[productId] ?? [];

  double getCurrentStock(int productId) => _currentStock[productId] ?? 0.0;

  Future<void> loadEntriesForProduct(int productId, double initialStock) async {
    _isLoading = true;
    // Use Future.microtask to avoid calling notifyListeners during build phase
    // (this method is often called from initState)
    Future.microtask(notifyListeners);
    final entries = await _db.getStockEntriesByProduct(productId);
    _sortEntries(entries);
    _entriesByProduct[productId] = entries;
    _currentStock[productId] = await _db.getCurrentStock(productId, initialStock);
    _isLoading = false;
    notifyListeners();
  }

  void _sortEntries(List<StockEntry> list) {
    list.sort((a, b) {
      final cmp = b.date.compareTo(a.date);
      if (cmp != 0) return cmp;
      final cmp2 = b.createdAt.compareTo(a.createdAt);
      if (cmp2 != 0) return cmp2;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
  }

  Future<void> addEntry(StockEntry entry, double initialStock) async {
    final id = await _db.insertStockEntry(entry);
    final newEntry = entry.copyWith(id: id);
    final list = _entriesByProduct[entry.productId] ??= [];
    list.add(newEntry);
    _sortEntries(list);
    _currentStock[entry.productId] =
        await _db.getCurrentStock(entry.productId, initialStock);
    notifyListeners();
    await loadDashboardStats();
  }

  Future<void> deleteEntry(int entryId, int productId, double initialStock) async {
    await _db.deleteStockEntry(entryId);
    _entriesByProduct[productId]?.removeWhere((e) => e.id == entryId);
    _currentStock[productId] =
        await _db.getCurrentStock(productId, initialStock);
    notifyListeners();
    await loadDashboardStats();
  }

  Future<void> updateEntry(StockEntry entry, double initialStock) async {
    await _db.updateStockEntry(entry);
    final list = _entriesByProduct[entry.productId];
    if (list != null) {
      final idx = list.indexWhere((e) => e.id == entry.id);
      if (idx != -1) {
        list[idx] = entry;
        _sortEntries(list);
      }
    }
    _currentStock[entry.productId] =
        await _db.getCurrentStock(entry.productId, initialStock);
    notifyListeners();
    await loadDashboardStats();
  }

  // ─── Dashboard Stats ─────────────────────────────────────────────────────────

  Map<int, Map<String, dynamic>> _sectionStats = {};
  Map<int, Map<String, dynamic>> get sectionStats => _sectionStats;

  Future<void> loadDashboardStats({bool forceLoading = false}) async {
    // Only set _isLoading true if we have no cached stats yet or if explicitly forced
    if (_dashboardStats.isEmpty || forceLoading) {
      _isLoading = true;
      notifyListeners();
    }

    final stats = await _db.getDashboardStats();
    _dashboardStats = stats;
    
    final secStats = stats['section_stats'] as Map<int, Map<String, dynamic>>?;
    if (secStats != null) {
      _sectionStats = secStats;
    }

    final cachedEntries = stats['all_entries'] as List<StockEntry>?;
    if (cachedEntries != null && cachedEntries.isNotEmpty) {
      _allEntries = cachedEntries;
    }
    
    final Map<int, double>? pStocks = _dashboardStats['product_stocks'] as Map<int, double>?;
    if (pStocks != null) {
      _currentStock.addAll(pStocks);
    }
    
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadAllEntries({
    int? sectionId,
    int? productId,
    String? billNo,
    DateTime? fromDate,
    DateTime? toDate,
    bool showLoading = true,
  }) async {
    // If showLoading is true but we already have cached entries and no active search/filters,
    // show existing data instantly and update silently
    final hasFilters = sectionId != null || productId != null || (billNo != null && billNo.isNotEmpty) || fromDate != null || toDate != null;
    
    if (showLoading && (_allEntries.isEmpty || hasFilters)) {
      _isLoading = true;
      notifyListeners();
    }
    
    _allEntries = await _db.getAllStockEntries(
      sectionId: sectionId,
      productId: productId,
      billNo: billNo,
      fromDate: fromDate,
      toDate: toDate,
    );
    _isLoading = false;
    notifyListeners();
  }
}
