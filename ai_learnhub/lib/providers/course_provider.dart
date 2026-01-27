import 'package:flutter/material.dart';

class CourseProvider with ChangeNotifier {
  List<Map<String, dynamic>> _courses = [];
  bool _isLoading = false;

  List<Map<String, dynamic>> get courses => _courses;
  bool get isLoading => _isLoading;

  Future<void> fetchCourses() async {
    _isLoading = true;
    notifyListeners();

    // Simulate API call
    await Future.delayed(const Duration(seconds: 2));
    
    _courses = [
      {'id': 1, 'title': 'Mathematics 101', 'progress': 0.75},
      {'id': 2, 'title': 'Physics Advanced', 'progress': 0.60},
      {'id': 3, 'title': 'Chemistry Basics', 'progress': 0.45},
    ];

    _isLoading = false;
    notifyListeners();
  }
}
