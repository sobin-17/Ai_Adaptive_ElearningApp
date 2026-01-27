import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class LessonService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> createLesson({
    required int moduleId,
    required String title,
    required String content,
    required int duration,
    required int order,
    File? videoFile,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/api/modules/$moduleId/lessons/'),
    );

    request.headers['Authorization'] = 'Token $token';

    request.fields['title'] = title;
    request.fields['content'] = content;
    request.fields['duration_minutes'] = duration.toString();
    request.fields['order'] = order.toString();

    if (videoFile != null) {
      request.files.add(
        await http.MultipartFile.fromPath(
          'video', // 🔥 MUST MATCH Django
          videoFile.path,
        ),
      );
    }

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode != 201) {
      throw Exception('Failed to create lesson: $body');
    }
  }
}
