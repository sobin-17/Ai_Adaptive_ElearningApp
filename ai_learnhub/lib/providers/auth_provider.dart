import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider with ChangeNotifier {
  final String baseUrl = "http://192.168.1.3:8000/api";

  String? _token;
  String? _role;

  String? get token => _token;
  String? get role => _role;
  bool get isLoggedIn => _token != null;

  // 🔹 Load token on app start (Splash Screen)
  Future<void> loadAuth() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString("token");
    _role = prefs.getString("role");
    notifyListeners();
  }

  // 🔹 REGISTER
  Future<bool> register({
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      final res = await http.post(
        Uri.parse("$baseUrl/auth/register/"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": email,
          "password": password,
          "role": role,
        }),
      );

      return res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  // 🔹 LOGIN
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await http.post(
        Uri.parse("$baseUrl/auth/login/"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": email,
          "password": password,
        }),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);

        _token = data["access"] ?? data["token"];
        _role = data["role"];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString("token", _token!);
        await prefs.setString("role", _role!);

        notifyListeners();
        return _role;
      }
    } catch (_) {}

    return null;
  }

  // 🔹 LOGOUT
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _token = null;
    _role = null;
    notifyListeners();
  }

  // 🔹 AUTH HEADER FOR PROTECTED APIs
  Map<String, String> get authHeader {
    return {
      "Content-Type": "application/json",
      "Authorization": "Bearer $_token",
    };
  }

  /// 🔹 PROFILE API
  Future<Map<String, dynamic>?> getProfile() async {
    if (_token == null) return null;

    final response = await http.get(
      Uri.parse("$baseUrl/auth/profile/"),
      headers: authHeader,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  }
}
