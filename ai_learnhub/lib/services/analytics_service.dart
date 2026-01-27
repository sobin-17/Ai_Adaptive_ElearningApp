// lib/services/analytics_service.dart

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../models/analytics.dart';
import 'dart:async';

class AnalyticsService {
  static const int _timeoutSeconds = 30;

  static Future<String?> _getValidToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token')?.trim();
    if (token == null || token.isEmpty) {
      debugPrint('❌ No token found in SharedPreferences');
      return null;
    }
    debugPrint('🔑 Token found for analytics');
    return token;
  }

  /// Track quiz attempt automatically
  static Future<bool> trackQuizAttempt({
    required int quizId,
    required int score,
    required int totalQuestions,
    required int timeSpentMinutes,
  }) async {
    try {
      final token = await _getValidToken();
      if (token == null) throw Exception('Not authenticated');

      final url = '${ApiConfig.baseUrl}/api/student/analytics/track-quiz/';
      debugPrint('🔵 POST track quiz attempt: $url');

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'quiz_id': quizId,
          'score': score,
          'total_questions': totalQuestions,
          'time_spent_minutes': timeSpentMinutes,
        }),
      ).timeout(const Duration(seconds: _timeoutSeconds));

      debugPrint('📥 Track quiz status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('✅ Quiz attempt tracked successfully');
        return true;
      } else {
        debugPrint('❌ Failed to track quiz: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('❌ trackQuizAttempt error: $e');
      return false;
    }
  }

  /// Get complete student analytics
  static Future<StudentAnalytics> getStudentAnalytics() async {
    try {
      final token = await _getValidToken();
      if (token == null) throw Exception('Not authenticated - Please login');

      final url = '${ApiConfig.baseUrl}/api/student/analytics/';
      debugPrint('🔵 GET student analytics: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      ).timeout(
        const Duration(seconds: _timeoutSeconds),
        onTimeout: () {
          throw TimeoutException('Connection timeout - Check server');
        },
      );

      debugPrint('📥 Analytics status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('✅ Analytics loaded successfully');
        return StudentAnalytics.fromJson(data);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw Exception('Session expired - Please login again');
      } else if (response.statusCode == 404) {
        // Return empty analytics if no data exists yet
        debugPrint('⚠️ No analytics data found - returning empty');
        return _getEmptyAnalytics();
      } else {
        debugPrint('❌ Error: ${response.body}');
        throw Exception('Failed to load analytics: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ getStudentAnalytics failed: $e');
      rethrow;
    }
  }

  /// Get personalized recommendations
  static Future<List<ContentRecommendation>> getRecommendations() async {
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
    );

    debugPrint('📥 Recommendations status: ${response.statusCode}');

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      final List<dynamic> list =
          decoded is Map && decoded.containsKey('recommendations')
              ? decoded['recommendations']
              : [];

      debugPrint('✅ Loaded ${list.length} recommendations');

      return list
          .map((json) => ContentRecommendation.fromJson(json))
          .toList();
    } else {
      debugPrint('❌ Recommendations failed: ${response.body}');
      return [];
    }
  } catch (e) {
    debugPrint('❌ getRecommendations error: $e');
    return [];
  }
}

  /// Get analytics dashboard summary (for dashboard quick view)
  static Future<Map<String, dynamic>> getAnalyticsSummary() async {
    try {
      final analytics = await getStudentAnalytics();
      return {
        'total_quizzes': analytics.totalQuizzesTaken,
        'average_score': analytics.overallAverageScore,
        'total_hours': (analytics.totalTimeSpent / 60).round(),
        'weak_areas_count': analytics.weakAreas.length,
      };
    } catch (e) {
      debugPrint('❌ getAnalyticsSummary error: $e');
      return {
        'total_quizzes': 0,
        'average_score': 0.0,
        'total_hours': 0,
        'weak_areas_count': 0,
      };
    }
  }

  /// Get weak areas specifically
  static Future<List<TopicPerformance>> getWeakAreas() async {
    try {
      final analytics = await getStudentAnalytics();
      debugPrint('✅ Found ${analytics.weakAreas.length} weak areas');
      return analytics.weakAreas;
    } catch (e) {
      debugPrint('❌ getWeakAreas error: $e');
      return [];
    }
  }

  /// Get topic performance summary
  static Future<List<TopicPerformance>> getTopicPerformances() async {
    try {
      final analytics = await getStudentAnalytics();
      return analytics.topicPerformances;
    } catch (e) {
      debugPrint('❌ getTopicPerformances error: $e');
      return [];
    }
  }

  /// Get recent quiz scores
  static Future<List<QuizScore>> getRecentQuizzes({int limit = 10}) async {
    try {
      final analytics = await getStudentAnalytics();
      return analytics.recentQuizzes.take(limit).toList();
    } catch (e) {
      debugPrint('❌ getRecentQuizzes error: $e');
      return [];
    }
  }

  /// Helper method to return empty analytics when no data exists
  static StudentAnalytics _getEmptyAnalytics() {
    return StudentAnalytics(
      totalQuizzesTaken: 0,
      overallAverageScore: 0.0,
      totalTimeSpent: 0,
      topicPerformances: [],
      weakAreas: [],
      learningPattern: LearningPattern(
        preferredTimeOfDay: 'Not determined',
        averageSessionDuration: 0.0,
        sessionsPerWeek: 0,
        learningPace: 'Not determined',
      ),
      recentQuizzes: [],
    );
  }
}