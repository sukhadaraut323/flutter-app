import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import '../models/user_model.dart';
import 'database_helper.dart';

class AuthService {
  final DatabaseHelper _db = DatabaseHelper();
  static const String _currentUserKey = 'current_user_id';
  SharedPreferences? _prefs;
  bool _isInitialized = false;

  // Singleton pattern
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;

  AuthService._internal();

  // Initialize shared preferences
  Future<void> init() async {
    if (!_isInitialized) {
      _prefs = await SharedPreferences.getInstance();
      _isInitialized = true;
    }
  }

  // Ensure initialization before accessing _prefs
  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      await init();
    }
  }

  // Get current user
  Future<UserModel?> getCurrentUser() async {
    await _ensureInitialized();
    final String? userId = _prefs!.getString(_currentUserKey);
    if (userId == null) return null;
    return await _db.getUser(userId);
  }

  // Hash password (for local storage security)
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Sign up with email and password
  Future<UserModel?> signUp({
    required String email,
    required String password,
    required String name,
    required String phoneNumber,
    required String bloodType,
    required bool isDonor,
    required List<String> organsDonating,
    String? address,
    String? profilePicture,
  }) async {
    try {
      await _ensureInitialized();
      
      // Check if user already exists
      final existingUser = await _db.getUserByEmail(email);
      if (existingUser != null) {
        throw Exception('User already exists');
      }

      // Create user ID (using timestamp + email hash for uniqueness)
      final String id = DateTime.now().millisecondsSinceEpoch.toString() +
          _hashPassword(email).substring(0, 8);

      // Create user model
      final UserModel user = UserModel(
        id: id,
        name: name,
        email: email,
        phoneNumber: phoneNumber,
        bloodType: bloodType,
        isDonor: isDonor,
        organsDonating: organsDonating,
        address: address,
        city: null,
        state: null,
        profileImage: null,
        lastDonationDate: null,
      );

      // Save user to database
      await _db.insertUser(user, password);

      // Set as current user
      await _prefs!.setString(_currentUserKey, user.id);

      return user;
    } catch (e) {
      print('Error signing up: $e');
      return null;
    }
  }

  // Sign in with email and password
  Future<UserModel?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _ensureInitialized();
      
      // Authenticate user with email and password
      final user = await _db.authenticateUser(email, password);
      if (user == null) {
        throw Exception('Invalid email or password');
      }

      // Store user ID in shared preferences
      await _prefs!.setString(_currentUserKey, user.id);

      return user;
    } catch (e) {
      print('Error signing in: $e');
      return null;
    }
  }

  // Clear all user data and sign out
  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      
      // Get current user to clear from database before clearing prefs
      final currentUserId = _prefs!.getString(_currentUserKey);
      if (currentUserId != null) {
        await _db.deleteUser(currentUserId);
      }
      
      // Clear all SharedPreferences data
      await _prefs!.clear();
    } catch (e) {
      print('Error signing out: $e');
      rethrow;
    }
  }

  // Update user location
  Future<UserModel> updateUserLocation(
      UserModel user, Position location) async {
    try {
      // Get the formatted address from the coordinates
      final List<Placemark> placemarks =
          await placemarkFromCoordinates(location.latitude, location.longitude);

      if (placemarks.isEmpty) {
        throw Exception('Could not determine location details');
      }

      final Placemark place = placemarks.first;
      final updatedUser = user.copyWith(
        address: '${place.street ?? ''}, ${place.subLocality ?? ''}',
        city: place.locality,
        state: place.administrativeArea,
      );

      await _db.updateUser(updatedUser);
      return updatedUser;
    } catch (e) {
      print('Error updating user location: $e');
      rethrow;
    }
  }

  // Check if user is logged in
  Future<bool> isLoggedIn() async {
    await _ensureInitialized();
    final userId = _prefs!.getString(_currentUserKey);
    if (userId == null) return false;

    final user = await _db.getUser(userId);
    return user != null;
  }

  // Update user profile
  Future<UserModel?> updateProfile({
    required String userId,
    String? name,
    String? phoneNumber,
    String? bloodType,
    bool? isDonor,
    List<String>? organsDonating,
    String? address,
    String? city,
    String? state,
  }) async {
    try {
      // Get current user data
      final currentUser = await _db.getUser(userId);
      if (currentUser == null) {
        throw Exception('User not found');
      }

      // Keep email and id unchanged
      final updatedUser = currentUser.copyWith(
        name: name ?? currentUser.name,
        bloodType: bloodType ?? currentUser.bloodType,
        isDonor: isDonor ?? currentUser.isDonor,
        organsDonating: isDonor == false
            ? []
            : (organsDonating ?? currentUser.organsDonating),
      );

      // Update in database
      await _db.updateUser(updatedUser);

      // No need to update shared preferences since user ID hasn't changed
      return updatedUser;
    } catch (e) {
      print('Error updating profile: $e');
      return null;
    }
  }

  // Delete current user's account
  Future<bool> deleteAccount() async {
    try {
      await _ensureInitialized();
      
      // Get current user ID
      final String? userId = _prefs!.getString(_currentUserKey);
      if (userId == null) {
        throw Exception('No user logged in');
      }

      // Get current user data to confirm it exists
      final currentUser = await _db.getUser(userId);
      if (currentUser == null) {
        throw Exception('User not found');
      }

      // Delete user from database
      await _db.deleteUser(userId);

      // Clear user session
      await _prefs!.remove(_currentUserKey);

      // Delete any user-specific data from SharedPreferences
      await _prefs!.remove('${userId}_settings');
      await _prefs!.remove('${userId}_preferences');

      return true;
    } catch (e) {
      print('Error deleting account: $e');
      return false;
    }
  }
}
