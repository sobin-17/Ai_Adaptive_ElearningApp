import 'dart:convert';
import 'package:ai_learnhub/config.dart';
import 'package:http/http.dart' as http;

Future<List<dynamic>> fetchRecommendations(String token) async {
  final response = await http.get(
    Uri.parse('${ApiConfig.baseUrl}/api/student/recommendations/'),
    headers: {
      'Authorization': 'Token $token',
    },
  );

  if (response.statusCode == 200) {
    return jsonDecode(response.body);
  } else {
    throw Exception('Failed to load recommendations');
  }
}
