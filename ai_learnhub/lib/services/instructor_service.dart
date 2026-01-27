import 'dart:convert';
import 'dart:io';
import 'package:ai_learnhub/screens/auth/auth_service.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ai_learnhub/config.dart';
import 'package:path/path.dart' as path;
import 'package:flutter/material.dart';
import '../models/course.dart';
import '../models/module.dart';
import '../models/lesson.dart';
import '../models/quiz.dart';

class InstructorService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // ==================== VIDEO UPLOAD ====================
  
  /// Uploads a video file to the server
  /// Returns the URL of the uploaded video or null if upload fails
  static Future<String?> uploadVideo(
    File videoFile, {
    required Function(double) onProgress,
  }) async {
    try {
      debugPrint('📤 Starting video upload...');
      
      final token = await _getToken();
      if (token == null) {
        debugPrint('❌ No authentication token found');
        throw Exception('Not authenticated');
      }
      
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/instructor/upload-video/');
      
      // Create multipart request
      var request = http.MultipartRequest('POST', uri);
      
      // Add authorization header
      request.headers['Authorization'] = 'Token $token';
      
      // Get file info
      var videoLength = await videoFile.length();
      debugPrint('📦 File size: ${(videoLength / (1024 * 1024)).toStringAsFixed(2)} MB');
      debugPrint('📦 File name: ${path.basename(videoFile.path)}');
      
      // Add the video file to the request
      var multipartFile = http.MultipartFile(
        'video', // This field name should match your backend
        videoFile.openRead(),
        videoLength,
        filename: path.basename(videoFile.path),
      );
      
      request.files.add(multipartFile);
      
      // Send the request
      debugPrint('🚀 Sending upload request to: $uri');
      var streamedResponse = await request.send();
      
      // Collect response bytes and track progress
      List<int> responseBytes = [];
      var totalBytes = streamedResponse.contentLength ?? 0;
      var receivedBytes = 0;
      
      await for (var chunk in streamedResponse.stream) {
        responseBytes.addAll(chunk);
        receivedBytes += chunk.length;
        
        // Update progress
        if (totalBytes > 0) {
          double progress = receivedBytes / totalBytes;
          onProgress(progress);
        } else {
          // If we don't know total size, just show some progress
          onProgress(0.5);
        }
      }
      
      // Convert response to string
      var responseBody = utf8.decode(responseBytes);
      
      debugPrint('📥 Response status: ${streamedResponse.statusCode}');
      debugPrint('📥 Response body: $responseBody');
      
      if (streamedResponse.statusCode == 200 || streamedResponse.statusCode == 201) {
        // Parse JSON response
        final responseData = json.decode(responseBody);
        
        // Extract video URL from response
        // Adjust these field names based on your backend response structure
        String? videoUrl = responseData['video_url'] ?? 
                          responseData['videoUrl'] ?? 
                          responseData['url'] ?? 
                          responseData['file_url'] ??
                          responseData['path'];
        
        if (videoUrl != null && videoUrl.isNotEmpty) {
          debugPrint('✅ Video uploaded successfully: $videoUrl');
          onProgress(1.0); // Ensure progress shows 100%
          return videoUrl;
        } else {
          debugPrint('❌ No video URL in response');
          debugPrint('Response data: $responseData');
          return null;
        }
      } else {
        debugPrint('❌ Upload failed with status: ${streamedResponse.statusCode}');
        debugPrint('Error body: $responseBody');
        return null;
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Error uploading video: $e');
      debugPrint('Stack trace: $stackTrace');
      return null;
    }
  }

  // ==================== MODULE MANAGEMENT ====================
  
  // Get modules for a course
  static Future<List<Module>> getCourseModules(int courseId) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/instructor/courses/$courseId/modules/'),
      headers: {
        'Authorization': 'Token $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return (data['modules'] as List)
          .map((m) => Module.fromJson(m))
          .toList();
    } else {
      throw Exception('Failed to load modules');
    }
  }

  // Create a module
  static Future<bool> createModule({
    required int courseId,
    required String title,
    required String description,
    required int order,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/instructor/courses/$courseId/modules/'),
      headers: {
        'Authorization': 'Token $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'title': title,
        'description': description,
        'order': order,
      }),
    );

    return response.statusCode == 201;
  }

  // ==================== LESSON MANAGEMENT ====================

  // Get lessons for a module
  static Future<List<Lesson>> getModuleLessons(int moduleId) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/instructor/modules/$moduleId/lessons/'),
      headers: {
        'Authorization': 'Token $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return (data['lessons'] as List)
          .map((l) => Lesson.fromJson(l))
          .toList();
    } else {
      throw Exception('Failed to load lessons');
    }
  }

  // Create a lesson
  static Future<bool> createLesson({
  required int moduleId,
  required String title,
  required String content,
  required int durationMinutes,
  required int order,
  required File videoFile,
}) async {

  final token = await _getToken();
  if (token == null) throw Exception('Not authenticated');

  final request = http.MultipartRequest(
    'POST',
    Uri.parse('${ApiConfig.baseUrl}/api/instructor/modules/$moduleId/lessons/'),
  );

  request.headers['Authorization'] = 'Token $token';

  request.fields['title'] = title;
  request.fields['content'] = content;
  request.fields['duration_minutes'] = durationMinutes.toString();
  request.fields['order'] = order.toString();

  request.files.add(
    await http.MultipartFile.fromPath(
      'video', // MUST MATCH Django
      videoFile.path,
    ),
  );

  final response = await request.send();
  final body = await response.stream.bytesToString();

  if (response.statusCode == 201) {
    return true;
  } else {
    throw Exception(body);
  }
}


  // ==================== QUIZ MANAGEMENT ====================

  // Get quizzes for a course
  static Future<List<Quiz>> getCourseQuizzes(int courseId) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/instructor/courses/$courseId/quizzes/'),
      headers: {
        'Authorization': 'Token $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return (data['quizzes'] as List)
          .map((q) => Quiz.fromJson(q))
          .toList();
    } else {
      throw Exception('Failed to load quizzes');
    }
  }

  // Create a quiz
  static Future<Map<String, dynamic>?> createQuiz({
    required int courseId,
    required String title,
    required String description,
    required int durationMinutes,
    required double passingScore,
    required int totalMarks,
    int? moduleId,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final body = {
      'title': title,
      'description': description,
      'duration_minutes': durationMinutes,
      'passing_score': passingScore,
      'total_marks': totalMarks,
    };

    if (moduleId != null) {
      body['module_id'] = moduleId;
    }

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/instructor/courses/$courseId/quizzes/'),
      headers: {
        'Authorization': 'Token $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    }
    return null;
  }

  // Add question to quiz
  static Future<bool> addQuizQuestion({
    required int quizId,
    required String questionText,
    required String optionA,
    required String optionB,
    required String optionC,
    required String optionD,
    required String correctAnswer,
    required int marks,
    required String difficulty,
    String? explanation,
    required int order,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/instructor/quizzes/$quizId/questions/'),
      headers: {
        'Authorization': 'Token $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'question_text': questionText,
        'option_a': optionA,
        'option_b': optionB,
        'option_c': optionC,
        'option_d': optionD,
        'correct_answer': correctAnswer,
        'marks': marks,
        'difficulty': difficulty,
        'explanation': explanation ?? '',
        'order': order,
      }),
    );

    return response.statusCode == 201;
  }
}