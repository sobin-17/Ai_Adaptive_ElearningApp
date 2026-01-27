import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ai_learnhub/config.dart';
import '../models/quiz.dart';
import '../models/quiz_submission.dart';

class QuizService {
  // Private helper to get auth token
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Ensure user is authenticated
  static Future<String> _requireAuth() async {
    final token = await _getToken();
    if (token == null) throw Exception('Authentication required. Please log in.');
    return token;
  }

  /// Student: Fetch a single quiz by ID (to start/take it)
  static Future<Quiz> getQuiz(int quizId) async {
    final token = await _requireAuth();

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/student/quizzes/$quizId/'),
      headers: {'Authorization': 'Token $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Quiz.fromJson(data['quiz'] ?? data);
    } else if (response.statusCode == 403 || response.statusCode == 404) {
      throw Exception('Quiz not available or access denied.');
    } else {
      throw Exception('Failed to load quiz (Status: ${response.statusCode})');
    }
  }

  /// Student: Check if this quiz was already attempted and passed
  /// Returns submission data if exists, null if no attempt, throws on error
  static Future<Map<String, dynamic>?> getQuizSubmissionHistory(int quizId) async {
    final token = await _requireAuth();

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/student/quizzes/$quizId/submission/'),
      headers: {'Authorization': 'Token $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['submission'];
    } else if (response.statusCode == 404) {
      return null; // No previous submission
    } else {
      throw Exception('Failed to check quiz history');
    }
  }

  /// Student: Submit answers for a quiz
  static Future<QuizSubmission> submitQuiz(
    int quizId,
    Map<int, String> answers, // questionId -> selected option (A/B/C/D)
    int timeTakenMinutes,
  ) async {
    final token = await _requireAuth();

    final payload = {
      'answers': answers.map((key, value) => MapEntry(key.toString(), value)),
      'time_taken_minutes': timeTakenMinutes,
    };

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/student/quizzes/$quizId/submit/'),
      headers: {
        'Authorization': 'Token $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return QuizSubmission.fromJson(data['submission']);
    } else {
      final errorBody = response.body.isNotEmpty ? jsonDecode(response.body) : null;
      final message = errorBody?['detail'] ?? errorBody?['error'] ?? 'Unknown error';
      throw Exception('Submission failed: $message');
    }
  }

  /// Student: Get list of all quizzes in a specific course (for listing)
  static Future<List<dynamic>> getCourseQuizzes(int courseId) async {
    final token = await _requireAuth();

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/student/courses/$courseId/quizzes/'),
      // Prefer student endpoint if available, fallback to instructor (some backends allow enrolled students)
      headers: {'Authorization': 'Token $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return List<dynamic>.from(data['quizzes'] ?? data);
    } else {
      throw Exception('Failed to load course quizzes');
    }
  }

  /// Student: Get full quiz history across all courses
  static Future<List<QuizSubmission>> getQuizHistory() async {
    final token = await _requireAuth();

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/student/quiz-history/'),
      headers: {'Authorization': 'Token $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List submissions = data['submissions'] ?? [];
      return submissions.map((json) => QuizSubmission.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load quiz history');
    }
  }

  /// Optional: Get all available quizzes for the student (across enrolled courses)
  static Future<List<dynamic>> getAvailableQuizzes() async {
    final token = await _requireAuth();

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/student/quizzes/'),
      headers: {'Authorization': 'Token $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return List<dynamic>.from(data['quizzes'] ?? data);
    } else {
      throw Exception('Failed to load available quizzes');
    }
  }

  /// Student: Generate an adaptive quiz based on weak topics
static Future<int?> generateAdaptiveQuiz() async {
  final token = await _requireAuth();

  final response = await http.post(
    Uri.parse('${ApiConfig.baseUrl}/api/student/generate-adaptive-quiz/'),
    headers: {'Authorization': 'Token $token'},
  );

  // ✅ Quiz created
  if (response.statusCode == 201) {
    final data = jsonDecode(response.body);
    return data['quiz_id'];
  }

  // ✅ No weak topics → NO ERROR
  if (response.statusCode == 204) {
    return null;
  }

  // ❌ Real failure
  throw Exception('Server error (${response.statusCode})');
}


static Future<bool> hasWeakTopics() async {
  final token = await _requireAuth();

  final response = await http.get(
    Uri.parse('${ApiConfig.baseUrl}/api/student/weak-topics/'),
    headers: {'Authorization': 'Token $token'},
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    return data['has_weak_topics'] == true;
  }

  return false;
}

}