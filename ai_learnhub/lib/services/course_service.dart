import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ai_learnhub/config.dart';
import '../models/course.dart';

class CourseService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Student: Get all courses
  static Future<List<Course>> getStudentCourses() async {
    try {
      final token = await _getToken();
      if (token == null) throw Exception('Not authenticated');

      print('=== FETCHING STUDENT COURSES ===');
      print('URL: ${ApiConfig.baseUrl}/api/student/courses/');
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/student/courses/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      );

      print('Response status: ${response.statusCode}');
      print('Response headers: ${response.headers}');
      print('Response body length: ${response.body.length}');
      print('Response body RAW: "${response.body}"');

      if (response.statusCode == 200) {
        // Check if body is empty
        if (response.body.isEmpty) {
          print('Response body is empty');
          return [];
        }

        final data = jsonDecode(response.body);
        print('Decoded data type: ${data.runtimeType}');
        print('Decoded data keys: ${data is Map ? data.keys.toList() : "Not a map"}');
        print('Full decoded data: $data');
        
        // Handle different response formats
        List<dynamic> coursesData;
        
        if (data is List) {
          // Response is directly an array
          print('Response is a direct array');
          coursesData = data;
        } else if (data is Map) {
          print('Response is a map');
          // Check for different possible keys
          if (data.containsKey('courses')) {
            print('Found "courses" key');
            coursesData = data['courses'] as List<dynamic>;
          } else if (data.containsKey('data')) {
            print('Found "data" key');
            coursesData = data['data'] as List<dynamic>;
          } else if (data.containsKey('results')) {
            print('Found "results" key');
            coursesData = data['results'] as List<dynamic>;
          } else {
            print('ERROR: No recognized key found in response');
            print('Available keys: ${data.keys.toList()}');
            throw Exception('Invalid response format: no courses array found');
          }
        } else {
          print('ERROR: Response is neither List nor Map');
          throw Exception('Invalid response format: unexpected data type');
        }
        
        print('Courses array length: ${coursesData.length}');
        
        if (coursesData.isEmpty) {
          print('No courses found in response');
          return [];
        }
        
        // Print first course structure
        print('First course RAW: ${coursesData[0]}');
        if (coursesData[0] is Map) {
          final firstCourse = coursesData[0] as Map;
          print('First course keys: ${firstCourse.keys.toList()}');
          firstCourse.forEach((key, value) {
            print('  Field "$key": value="$value", type=${value.runtimeType}');
          });
        }
        
        // Parse courses
        final List<Course> courses = [];
        for (var i = 0; i < coursesData.length; i++) {
          try {
            print('--- Parsing course $i ---');
            final courseJson = coursesData[i] as Map<String, dynamic>;
            final course = Course.fromJson(courseJson);
            courses.add(course);
            print('✓ Successfully parsed course $i: ${course.title}');
          } catch (e, stackTrace) {
            print('✗ ERROR parsing course $i:');
            print('  Error: $e');
            print('  Stack trace: $stackTrace');
            print('  Course data: ${coursesData[i]}');
          }
        }
        
        print('=== Successfully loaded ${courses.length} courses ===');
        return courses;
        
      } else {
        print('ERROR: Bad status code ${response.statusCode}');
        print('Response body: ${response.body}');
        throw Exception('Failed to load courses: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      print('=== FATAL ERROR in getStudentCourses ===');
      print('Error: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  // Student: Enroll in course
  static Future<bool> enrollInCourse(int courseId) async {
    try {
      final token = await _getToken();
      if (token == null) throw Exception('Not authenticated');

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/student/courses/$courseId/enroll/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      );

      return response.statusCode == 201;
    } catch (e) {
      print('Error in enrollInCourse: $e');
      return false;
    }
  }

  // Student: Get course details
  static Future<CourseDetail> getCourseDetail(int courseId) async {
    try {
      final token = await _getToken();
      if (token == null) throw Exception('Not authenticated');

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/student/courses/$courseId/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return CourseDetail.fromJson(data);
      } else {
        throw Exception('Failed to load course details: ${response.statusCode}');
      }
    } catch (e) {
      print('Error in getCourseDetail: $e');
      rethrow;
    }
  }

  // Instructor: Get instructor courses
  static Future<List<Course>> getInstructorCourses() async {
    try {
      final token = await _getToken();
      if (token == null) throw Exception('Not authenticated');

      print('=== FETCHING INSTRUCTOR COURSES ===');
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/instructor/courses/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        if (response.body.isEmpty) return [];
        
        final data = jsonDecode(response.body);
        
        List<dynamic> coursesData;
        if (data is List) {
          coursesData = data;
        } else if (data is Map && data.containsKey('courses')) {
          coursesData = data['courses'] as List<dynamic>;
        } else {
          throw Exception('Invalid response format');
        }
        
        final List<Course> courses = [];
        for (var i = 0; i < coursesData.length; i++) {
          try {
            final course = Course.fromJson(coursesData[i] as Map<String, dynamic>);
            courses.add(course);
          } catch (e) {
            print('ERROR parsing instructor course $i: $e');
          }
        }
        
        return courses;
      } else {
        throw Exception('Failed to load courses: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      print('=== ERROR in getInstructorCourses ===');
      print('Error: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }
}