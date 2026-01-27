import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ai_learnhub/config.dart';
import '../models/lesson.dart';

class ProgressService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Get lesson progress
  static Future<LessonProgress?> getLessonProgress(int lessonId) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/student/lessons/$lessonId/progress/'),
      headers: {
        'Authorization': 'Token $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return LessonProgress.fromJson(jsonDecode(response.body));
    }
    return null;
  }

  // Update lesson progress
  static Future<bool> updateLessonProgress(
    int lessonId, {
    required bool completed,
    required int timeSpent,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/student/lessons/$lessonId/progress/'),
      headers: {
        'Authorization': 'Token $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'completed': completed,
        'time_spent_minutes': timeSpent,
      }),
    );

    return response.statusCode == 200;
  }
}