import 'package:ai_learnhub/models/module.dart';
import 'package:ai_learnhub/utils/json_utils.dart';

class Course {
  final int id;
  final String title;
  final String description;
  final String instructorName;
  final int studentCount;
  final bool isEnrolled;
  final String createdAt;

  Course({
    required this.id,
    required this.title,
    required this.description,
    required this.instructorName,
    required this.studentCount,
    this.isEnrolled = false,
    required this.createdAt,
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: JsonUtils.parseInt(json['id']),
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      instructorName: json['instructor_name'] ?? '',
      studentCount: JsonUtils.parseInt(json['student_count']),
      isEnrolled: json['is_enrolled'] ?? false,
      createdAt: json['created_at'] ?? '',
    );
  }
}

class CourseDetail {
  final int id;
  final String title;
  final String description;
  final String instructorName;
  final List<Module> modules;
  final int totalModules;
  final int totalLessons;

  CourseDetail({
    required this.id,
    required this.title,
    required this.description,
    required this.instructorName,
    required this.modules,
    required this.totalModules,
    required this.totalLessons,
  });

  factory CourseDetail.fromJson(Map<String, dynamic> json) {
    return CourseDetail(
      id: JsonUtils.parseInt(json['id']),
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      instructorName: json['instructor_name'] ?? '',
      modules: (json['modules'] as List?)
              ?.map((m) => Module.fromJson(m))
              .toList() ??
          [],
      totalModules: JsonUtils.parseInt(json['total_modules']),
      totalLessons: JsonUtils.parseInt(json['total_lessons']),
    );
  }
}