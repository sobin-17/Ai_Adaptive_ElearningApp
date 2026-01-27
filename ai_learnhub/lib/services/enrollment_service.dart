import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../models/enrollment.dart';
import 'dart:async';  // ← Add this line

class EnrollmentService {
  static const int _timeoutSeconds = 80;

  static Future<String?> _getValidToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token')?.trim();
    if (token == null || token.isEmpty) {
      debugPrint('❌ No token found in SharedPreferences');
      return null;
    }
    debugPrint('🔑 Token found (length: ${token.length})');
    return token;
  }

  static Future<void> _handleUnauthorized() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    // You can add global navigation here if you have a navigator key
    debugPrint('⚠️ Token removed - user should be redirected to login');
  }

  /// Get enrolled courses for the student
  static Future<List<Enrollment>> getEnrolledCourses() async {
    try {
      final token = await _getValidToken();
      if (token == null) throw Exception('Not authenticated - Please login');

      final url = '${ApiConfig.baseUrl}/api/student/courses/';
      debugPrint('🔵 GET enrolled courses: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      ).timeout(
        const Duration(seconds: _timeoutSeconds),
        onTimeout: () {
          debugPrint('❌ TIMEOUT: $url');
          throw TimeoutException('Connection timeout - Check server');
        },
      );

      debugPrint('📥 Status: ${response.statusCode} | Length: ${response.body.length}');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        debugPrint('✅ Received ${data.length} courses');

        final enrolled = data
            .where((json) => json['is_enrolled'] == true)
            .map((json) => Enrollment.fromJson(json))
            .toList();

        debugPrint('✅ Filtered enrolled: ${enrolled.length}');
        return enrolled;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        await _handleUnauthorized();
        throw Exception('Session expired - Please login again');
      } else {
        debugPrint('❌ Error body: ${response.body.substring(0, 300)}...');
        throw Exception('Failed to load courses: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ getEnrolledCourses failed: $e');
      rethrow;
    }
  }

  /// Get enrollment statistics
  static Future<Map<String, dynamic>> getEnrollmentStats() async {
    try {
      final token = await _getValidToken();
      if (token == null) throw Exception('Not authenticated');

      final url = '${ApiConfig.baseUrl}/api/student/stats/';
      debugPrint('🔵 GET stats: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: _timeoutSeconds));

      debugPrint('📥 Stats status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final stats = jsonDecode(response.body) as Map<String, dynamic>;
        debugPrint('✅ Stats loaded: $stats');
        return stats;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        await _handleUnauthorized();
        throw Exception('Session expired');
      } else {
        debugPrint('⚠️ Stats failed: ${response.statusCode}');
        return {
          'total_courses': 0,
          'total_hours': 0,
          'completed_quizzes': 0,
          'average_progress': 0.0,
        };
      }
    } catch (e) {
      debugPrint('⚠️ getEnrollmentStats error: $e');
      return {
        'total_courses': 0,
        'total_hours': 0,
        'completed_quizzes': 0,
        'average_progress': 0.0,
      };
    }
  }

  /// Get recent activity
  static Future<List<Map<String, dynamic>>> getRecentActivity() async {
    try {
      final token = await _getValidToken();
      if (token == null) throw Exception('Not authenticated');

      final url = '${ApiConfig.baseUrl}/api/student/activity/';
      debugPrint('🔵 GET activity: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: _timeoutSeconds));

      debugPrint('📥 Activity status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        debugPrint('✅ Got ${data.length} activities');
        return data.cast<Map<String, dynamic>>();
      } else {
        debugPrint('⚠️ Activity failed: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      debugPrint('⚠️ getRecentActivity error: $e');
      return [];
    }
  }

  /// Enroll in a course
  static Future<bool> enrollInCourse(int courseId) async {
    try {
      final token = await _getValidToken();
      if (token == null) throw Exception('Not authenticated');

      final url = '${ApiConfig.baseUrl}/api/student/courses/$courseId/enroll/';
      debugPrint('🔵 POST enroll: $url');

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: _timeoutSeconds));

      debugPrint('📥 Enroll status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('✅ Enrolled successfully');
        return true;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        await _handleUnauthorized();
        throw Exception('Session expired');
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['error'] ?? 'Failed to enroll');
      }
    } catch (e) {
      debugPrint('❌ Enroll error: $e');
      rethrow;
    }
  }

  /// Get all courses (enrolled + available)
  static Future<List<Map<String, dynamic>>> getAllCourses() async {
    try {
      final token = await _getValidToken();
      if (token == null) throw Exception('Not authenticated');

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/student/courses/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: _timeoutSeconds));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load courses: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error getting all courses: $e');
      rethrow;
    }
  }

  /// Get recommendations (updated with proper error handling)
  static Future<List<Map<String, dynamic>>> getRecommendations() async {
    try {
      final token = await _getValidToken();
      if (token == null) throw Exception('Not authenticated');

      final url = '${ApiConfig.baseUrl}/api/student/recommendations/';
      debugPrint('🔵 GET recommendations: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: _timeoutSeconds));

      debugPrint('📥 Recommendations status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        debugPrint('✅ Recommendations loaded: ${data.length} items');
        return data.cast<Map<String, dynamic>>();
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        await _handleUnauthorized();
        throw Exception('Session expired - Please login again');
      } else {
        debugPrint('❌ Recommendations failed: ${response.body}');
        return [];
      }
    } catch (e) {
      debugPrint('❌ getRecommendations failed: $e');
      return [];
    }
  }
}