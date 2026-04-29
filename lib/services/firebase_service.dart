import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:firebase_storage/firebase_storage.dart';
import '../models/user.dart';
import '../models/property.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final auth.FirebaseAuth _firebaseAuth = auth.FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  factory FirebaseService() {
    return _instance;
  }

  FirebaseService._internal();

  // ==================== AUTH OPERATIONS ====================

  /// Register a new user
  Future<auth.UserCredential> registerUser(
    String email,
    String password,
    String name,
    String phone,
    String role,
  ) async {
    try {
      // Create Firebase Auth user
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Create user document in Firestore
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'id': userCredential.user!.uid,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'isVerified': false,
        'profileImage': null,
        'bio': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return userCredential;
    } catch (e) {
      rethrow;
    }
  }

  /// Login user
  Future<auth.UserCredential> loginUser(String email, String password) async {
    try {
      return await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Get current user from Firestore
  Future<User?> getCurrentUser() async {
    try {
      final uid = _firebaseAuth.currentUser?.uid;
      if (uid == null) return null;

      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return null;

      return _userFromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  /// Stream of current user
  Stream<User?> getCurrentUserStream() {
    return _firebaseAuth.authStateChanges().asyncExpand((auth.User? firebaseUser) async* {
      try {
        if (firebaseUser == null) {
          yield null;
        } else {
          try {
            final doc = await _firestore.collection('users').doc(firebaseUser.uid).get();
            if (doc.exists) {
              yield _userFromFirestore(doc);
            } else {
              yield null;
            }
          } catch (e) {
            // If Firestore lookup fails, still yield null to allow the app to continue
            yield null;
          }
        }
      } catch (e) {
        // Catch any platform channel errors
        yield null;
      }
    });
  }

  /// Update user profile
  Future<void> updateUserProfile({
    required String userId,
    String? name,
    String? phone,
    String? bio,
    String? profileImage,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (name != null) updateData['name'] = name;
      if (phone != null) updateData['phone'] = phone;
      if (bio != null) updateData['bio'] = bio;
      if (profileImage != null) updateData['profileImage'] = profileImage;

      await _firestore.collection('users').doc(userId).update(updateData);
    } catch (e) {
      rethrow;
    }
  }

  /// Logout user
  Future<void> logoutUser() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      rethrow;
    }
  }

  /// Get current auth user
  auth.User? get currentAuthUser => _firebaseAuth.currentUser;

  // ==================== PROPERTY OPERATIONS ====================

  /// Get all available properties stream (real-time)
  Stream<List<Property>> getPropertiesStream({
    double? minPrice,
    double? maxPrice,
  }) {
    Query<Map<String, dynamic>> query =
        _firestore.collection('properties').where('isAvailable', isEqualTo: true);

    if (minPrice != null) {
      query = query.where('price', isGreaterThanOrEqualTo: minPrice);
    }

    if (maxPrice != null) {
      query = query.where('price', isLessThanOrEqualTo: maxPrice);
    }

    return query.orderBy('createdAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => _propertyFromFirestore(doc)).toList();
    });
  }

  /// Search properties by location or title
  Future<List<Property>> searchProperties(String query) async {
    try {
      // Search in title
      final titleResults = await _firestore
          .collection('properties')
          .where('isAvailable', isEqualTo: true)
          .where('title', isGreaterThanOrEqualTo: query)
          .where('title', isLessThan: query + 'z')
          .get();

      // Search in location
      final locationResults = await _firestore
          .collection('properties')
          .where('isAvailable', isEqualTo: true)
          .where('location', isGreaterThanOrEqualTo: query)
          .where('location', isLessThan: query + 'z')
          .get();

      // Combine and deduplicate
      final allDocs = <QueryDocumentSnapshot<Map<String, dynamic>>>{};
      allDocs.addAll(titleResults.docs);
      allDocs.addAll(locationResults.docs);

      return allDocs.map((doc) => _propertyFromFirestore(doc)).toList();
    } catch (e) {
      rethrow;
    }
  }

  /// Get property by ID
  Future<Property?> getPropertyById(String id) async {
    try {
      final doc = await _firestore.collection('properties').doc(id).get();
      if (!doc.exists) return null;
      return _propertyFromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  /// Get landlord's properties
  Stream<List<Property>> getLandlordPropertiesStream(String landlordId) {
    return _firestore
        .collection('properties')
        .where('landlordId', isEqualTo: landlordId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => _propertyFromFirestore(doc)).toList();
    });
  }

  /// Add new property
  Future<String> addProperty(Property property) async {
    try {
      final docRef = await _firestore.collection('properties').add({
        'title': property.title,
        'description': property.description,
        'price': property.price,
        'area': property.area,
        'bedrooms': property.bedrooms,
        'bathrooms': property.bathrooms,
        'location': property.location,
        'latitude': property.latitude,
        'longitude': property.longitude,
        'imageUrls': property.imageUrls,
        'amenities': property.amenities,
        'propertyType': property.propertyType,
        'landlordId': property.landlordId,
        'landlordName': property.landlordName,
        'isAvailable': property.isAvailable,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  /// Update property
  Future<void> updateProperty(String propertyId, Property property) async {
    try {
      await _firestore.collection('properties').doc(propertyId).update({
        'title': property.title,
        'description': property.description,
        'price': property.price,
        'area': property.area,
        'bedrooms': property.bedrooms,
        'bathrooms': property.bathrooms,
        'location': property.location,
        'latitude': property.latitude,
        'longitude': property.longitude,
        'imageUrls': property.imageUrls,
        'amenities': property.amenities,
        'isAvailable': property.isAvailable,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Delete property
  Future<void> deleteProperty(String propertyId) async {
    try {
      await _firestore.collection('properties').doc(propertyId).delete();
    } catch (e) {
      rethrow;
    }
  }

  // ==================== HELPER METHODS ====================

  /// Convert Firestore document to User model
  User _userFromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return User(
      id: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      role: data['role'] ?? 'renter',
      profileImage: data['profileImage'],
      bio: data['bio'],
      isVerified: data['isVerified'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert Firestore document to Property model
  Property _propertyFromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final imageUrlsList = data['imageUrls'];
    final amenitiesList = data['amenities'];
    
    return Property(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      area: (data['area'] ?? 0).toDouble(),
      bedrooms: data['bedrooms'] ?? 0,
      bathrooms: data['bathrooms'] ?? 0,
      location: data['location'] ?? '',
      latitude: (data['latitude'] ?? 0).toDouble(),
      longitude: (data['longitude'] ?? 0).toDouble(),
      imageUrls: imageUrlsList != null 
          ? (imageUrlsList as List<dynamic>).cast<String>().toList()
          : [],
      amenities: amenitiesList != null
          ? (amenitiesList as List<dynamic>).cast<String>().toList()
          : [],
      propertyType: data['propertyType'] ?? 'apartment',
      landlordId: data['landlordId'] ?? '',
      landlordName: data['landlordName'] ?? '',
      isAvailable: data['isAvailable'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
