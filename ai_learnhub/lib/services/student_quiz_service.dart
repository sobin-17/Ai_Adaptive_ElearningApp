import 'dart:convert';
import 'package:ai_learnhub/config.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class StudentQuizService {
  static Future<String?> _token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<List> getAvailableQuizzes() async {
    final token = await _token();
    final res = await http.get(
      Uri.parse("${ApiConfig.baseUrl}/api/student/quizzes/"),
      headers: {"Authorization": "Token $token"},
    );
    return jsonDecode(res.body);
  }

  static Future submitQuiz(Map payload) async {
    final token = await _token();
    return http.post(
      Uri.parse("${ApiConfig.baseUrl}/api/student/quizzes/submit/"),
      headers: {
        "Authorization": "Token $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode(payload),
    );
  }
}
