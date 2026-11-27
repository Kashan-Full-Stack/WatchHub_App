import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../data/dummy_data.dart';
import '../models/review.dart';
import '../models/watch.dart';

enum SortOption { popularity, priceLowHigh, priceHighLow, rating }

class WatchProvider extends ChangeNotifier {
  final List<Watch> _watches = List.from(dummyWatches);
  final List<Review> _reviews = List.from(dummyReviews);

  String _searchQuery = '';
  String _brandFilter = 'All';
  String _typeFilter = 'All';
  RangeValues _priceRange = RangeValues(0, 1500);
  SortOption _sortOption = SortOption.popularity;

  List<Watch> get allWatches => List.unmodifiable(_watches);
  List<Watch> get featured =>
      _watches.where((w) => w.isFeatured).toList();

  String get searchQuery => _searchQuery;
  String get brandFilter => _brandFilter;
  String get typeFilter => _typeFilter;
  RangeValues get priceRange => _priceRange;
  SortOption get sortOption => _sortOption;

  List<Watch> get filtered {
    var results = _watches.where((w) {
      final matchesQuery = _searchQuery.isEmpty ||
          w.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          w.brand.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesBrand = _brandFilter == 'All' || w.brand == _brandFilter;
      final matchesType = _typeFilter == 'All' || w.type == _typeFilter;
      final matchesPrice =
          w.price >= _priceRange.start && w.price <= _priceRange.end;
      return matchesQuery && matchesBrand && matchesType && matchesPrice;
    }).toList();

    switch (_sortOption) {
      case SortOption.priceLowHigh:
        results.sort((a, b) => a.price.compareTo(b.price));
        break;
      case SortOption.priceHighLow:
        results.sort((a, b) => b.price.compareTo(a.price));
        break;
      case SortOption.rating:
        results.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case SortOption.popularity:
        results.sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
        break;
    }
    return results;
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setBrandFilter(String brand) {
    _brandFilter = brand;
    notifyListeners();
  }

  void setTypeFilter(String type) {
    _typeFilter = type;
    notifyListeners();
  }

  void setPriceRange(RangeValues range) {
    _priceRange = range;
    notifyListeners();
  }

  void setSortOption(SortOption option) {
    _sortOption = option;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _brandFilter = 'All';
    _typeFilter = 'All';
    _priceRange = RangeValues(0, 1500);
    _sortOption = SortOption.popularity;
    notifyListeners();
  }

  List<Review> reviewsFor(String watchId) =>
      _reviews.where((r) => r.watchId == watchId).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  void addReview(Review review) {
    _reviews.add(review);
    notifyListeners();
  }

  void markHelpful(String reviewId) {
    final review = _reviews.firstWhere((r) => r.id == reviewId);
    review.helpfulCount += 1;
    notifyListeners();
  }

  // --- Admin panel operations ---
  void addWatch(Watch watch) {
    _watches.add(watch);
    notifyListeners();
  }

  void removeWatch(String watchId) {
    _watches.removeWhere((w) => w.id == watchId);
    notifyListeners();
  }

  void updateStock(String watchId, int stock) {
    final index = _watches.indexWhere((w) => w.id == watchId);
    if (index == -1) return;
    final old = _watches[index];
    _watches[index] = Watch(
      id: old.id,
      name: old.name,
      brand: old.brand,
      type: old.type,
      price: old.price,
      imageUrl: old.imageUrl,
      gallery: old.gallery,
      description: old.description,
      specifications: old.specifications,
      stock: stock,
      rating: old.rating,
      reviewCount: old.reviewCount,
      isFeatured: old.isFeatured,
    );
    notifyListeners();
  }
}
