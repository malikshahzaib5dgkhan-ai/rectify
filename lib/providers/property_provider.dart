import 'package:flutter/material.dart';
import '../models/property.dart';
import '../services/firebase_service.dart';

class PropertyProvider extends ChangeNotifier {
  // State variables
  List<Property> _properties = [];
  List<Property> _filteredProperties = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  double _minPrice = 0;
  double _maxPrice = 10000;
  final FirebaseService _firebaseService = FirebaseService();

  // Getters
  List<Property> get properties => _filteredProperties.isEmpty ? _properties : _filteredProperties;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  double get minPrice => _minPrice;
  double get maxPrice => _maxPrice;

  PropertyProvider() {
    _initializePropertiesListener();
  }

  /// Initialize real-time properties listener
  void _initializePropertiesListener() {
    _firebaseService.getPropertiesStream().listen(
      (properties) {
        _properties = properties;
        _filterProperties(); // Apply current filters
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = 'Failed to load properties: ${error.toString()}';
        notifyListeners();
      },
    );
  }

  /// Fetch properties from Firestore
  Future<void> fetchProperties() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // The properties are being streamed in real-time,
      // so this just notifies listeners that we're done loading
      await Future.delayed(const Duration(milliseconds: 500));

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to fetch properties: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Search properties by query
  Future<void> searchProperties(String query) async {
    try {
      _searchQuery = query;
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      if (query.isEmpty) {
        _filterProperties();
      } else {
        final results = await _firebaseService.searchProperties(query);
        _filteredProperties = results;
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Search failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Filter properties by price range
  void filterByPrice(double min, double max) {
    _minPrice = min;
    _maxPrice = max;
    _filterProperties();
  }

  /// Apply all filters
  void _filterProperties() {
    _filteredProperties = _properties.where((property) {
      final matchesQuery = _searchQuery.isEmpty ||
          property.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          property.location.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          property.description.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesPrice = property.price >= _minPrice && property.price <= _maxPrice;

      return matchesQuery && matchesPrice && property.isAvailable;
    }).toList();

    notifyListeners();
  }

  /// Reset all filters
  void resetFilters() {
    _searchQuery = '';
    _minPrice = 0;
    _maxPrice = 10000;
    _filteredProperties = [];
    notifyListeners();
  }

  /// Get single property by ID
  Future<Property?> getPropertyById(String id) async {
    try {
      return await _firebaseService.getPropertyById(id);
    } catch (e) {
      _errorMessage = 'Failed to load property: ${e.toString()}';
      notifyListeners();
      return null;
    }
  }

  /// Get landlord's properties stream
  Stream<List<Property>> getLandlordPropertiesStream(String landlordId) {
    return _firebaseService.getLandlordPropertiesStream(landlordId);
  }

  /// Add new property
  Future<bool> addProperty(
    String title,
    String description,
    double price,
    double area,
    int bedrooms,
    int bathrooms,
    String location,
    double latitude,
    double longitude,
    List<String> imageUrls,
    List<String> amenities,
    String propertyType,
    String landlordId,
    String landlordName,
  ) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final property = Property(
        id: '', // Firestore will generate the ID
        title: title,
        description: description,
        price: price,
        area: area,
        bedrooms: bedrooms,
        bathrooms: bathrooms,
        location: location,
        latitude: latitude,
        longitude: longitude,
        imageUrls: imageUrls,
        amenities: amenities,
        propertyType: propertyType,
        landlordId: landlordId,
        landlordName: landlordName,
        isAvailable: true,
        createdAt: DateTime.now(),
      );

      await _firebaseService.addProperty(property);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add property: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Update existing property
  Future<bool> updateProperty(
    String propertyId,
    String title,
    String description,
    double price,
    double area,
    int bedrooms,
    int bathrooms,
    String location,
    double latitude,
    double longitude,
    List<String> imageUrls,
    List<String> amenities,
    bool isAvailable,
  ) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Get current property to keep existing data
      final currentProperty = _properties.firstWhere((p) => p.id == propertyId);

      final updatedProperty = currentProperty.copyWith(
        title: title,
        description: description,
        price: price,
        area: area,
        bedrooms: bedrooms,
        bathrooms: bathrooms,
        location: location,
        latitude: latitude,
        longitude: longitude,
        imageUrls: imageUrls,
        amenities: amenities,
        isAvailable: isAvailable,
        updatedAt: DateTime.now(),
      );

      await _firebaseService.updateProperty(propertyId, updatedProperty);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update property: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Delete property
  Future<bool> deleteProperty(String propertyId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _firebaseService.deleteProperty(propertyId);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete property: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
