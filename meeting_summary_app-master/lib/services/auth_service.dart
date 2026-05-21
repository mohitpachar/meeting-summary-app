import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class AuthUser {
  final String id;
  final String name;
  final String email;
  final String? whatsapp;
  final String? avatar;

  AuthUser({
    required this.id,
    required this.name,
    required this.email,
    this.whatsapp,
    this.avatar,
  });

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
    id: j['id'], name: j['name'], email: j['email'],
    whatsapp: j['whatsapp'], avatar: j['avatar'],
  );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'email': email,
       'whatsapp': whatsapp, 'avatar': avatar};
}

class AuthService {
  static AuthUser? currentUser;
  static String? _token;

  static String? get token => _token;
  static bool get isLoggedIn => _token != null && currentUser != null;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('jwt_token');
    final userJson = prefs.getString('current_user');
    if (userJson != null) {
      currentUser = AuthUser.fromJson(
          Map<String, dynamic>.from(jsonDecode(userJson)));
    }
    if (_token != null) {
      ApiService.dio.options.headers['Authorization'] = 'Bearer $_token';
    }
  }

  static Future<bool> register(
      String name, String email, String password, String whatsapp) async {
    try {
      final res = await ApiService.dio.post('/api/auth/register', data: {
        'name': name,
        'email': email,
        'password': password,
        'whatsapp': whatsapp,
      });
      await _save(res.data['token'],
          Map<String, dynamic>.from(res.data['user']));
      return true;
    } catch (e) {
      print('Register error: $e');
      return false;
    }
  }

  static Future<bool> login(String email, String password) async {
    try {
      final res = await ApiService.dio.post(
        '/api/auth/login',
        data: {'email': email, 'password': password},
      );
      await _save(res.data['token'],
          Map<String, dynamic>.from(res.data['user']));
      return true;
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }

  static Future<void> _save(String token, Map<String, dynamic> userJson) async {
    _token = token;
    currentUser = AuthUser.fromJson(userJson);
    ApiService.dio.options.headers['Authorization'] = 'Bearer $token';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_token', token);
    await prefs.setString('current_user', jsonEncode(userJson));
  }

  static Future<void> logout() async {
    _token = null;
    currentUser = null;
    ApiService.dio.options.headers.remove('Authorization');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('current_user');
  }
}