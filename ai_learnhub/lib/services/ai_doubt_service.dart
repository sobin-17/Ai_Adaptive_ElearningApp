import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/doubt_response.dart';
import '../config.dart';

class AiDoubtService {
  static Future<DoubtResponse> askDoubt(String question) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      throw Exception('User not authenticated');
    }

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/ai/ask/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Token $token',
      },
      body: jsonEncode({
        'question': question,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to get AI response (${response.statusCode})',
      );
    }

    return DoubtResponse.fromJson(jsonDecode(response.body));
  }
}
