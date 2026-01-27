import 'package:ai_learnhub/models/lesson.dart';
import 'package:ai_learnhub/utils/json_utils.dart';

class Module {
  final int id;
  final String title;
  final String description;
  final int order;
  final List<Lesson> lessons;
  final int lessonCount;

  Module({
    required this.id,
    required this.title,
    required this.description,
    required this.order,
    required this.lessons,
    required this.lessonCount,
  });

  factory Module.fromJson(Map<String, dynamic> json) {
    return Module(
      id: JsonUtils.parseInt(json['id']),
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      order: JsonUtils.parseInt(json['order']),
      lessons: (json['lessons'] as List?)
              ?.map((l) => Lesson.fromJson(l))
              .toList() ??
          [],
      lessonCount: JsonUtils.parseInt(json['lesson_count']),
    );
  }
}