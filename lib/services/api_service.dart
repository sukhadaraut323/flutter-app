import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_model.dart';

class ApiService {
  static const String baseUrl = 'https://api.donorconnect.com'; // Replace with your actual API URL
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  static final ApiService _instance = ApiService._internal();

  factory ApiService() => _instance;

  ApiService._internal();

  // Headers for authentication
  Future<Map<String, String>> get _headers async {
    final token = await _secureStorage.read(key: 'auth_token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // Login user
  Future<UserModel> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // Store the JWT token
        await _secureStorage.write(key: 'auth_token', value: data['token']);
        return UserModel.fromMap(data['user']);
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw _handleError(e);
    }
  }

  // Register user
  Future<UserModel> register({
    required String email,
    required String password,
    required String name,
    required String bloodType,
    required bool isDonor,
    required List<String> organsDonating,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
          'name': name,
          'bloodType': bloodType,
          'isDonor': isDonor,
          'organsDonating': organsDonating,
        }),
      );

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        await _secureStorage.write(key: 'auth_token', value: data['token']);
        return UserModel.fromMap(data['user']);
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw _handleError(e);
    }
  }

  // Get user profile
  Future<UserModel> getUserProfile() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/user/profile'),
        headers: await _headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return UserModel.fromMap(data);
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw _handleError(e);
    }
  }

  // Update user profile
  Future<UserModel> updateProfile(UserModel user) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/user/profile'),
        headers: await _headers,
        body: json.encode(user.toMap()),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return UserModel.fromMap(data);
      } else {
        throw _handleError(response);
      }
    } catch (e) {
      throw _handleError(e);
    }
  }

  // Logout
  Future<void> logout() async {
    await _secureStorage.delete(key: 'auth_token');
  }

  // Check if user is authenticated
  Future<bool> isAuthenticated() async {
    final token = await _secureStorage.read(key: 'auth_token');
    return token != null;
  }

  // Handle API errors
  Exception _handleError(dynamic error) {
    if (error is http.Response) {
      final data = json.decode(error.body);
      return Exception(data['message'] ?? 'An error occurred');
    }
    return Exception('Network error occurred');
  }
}