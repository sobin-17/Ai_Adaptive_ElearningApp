import 'package:ai_learnhub/utils/json_utils.dart';

class Lesson {
  final int id;
  final String title;
  final String content;

  // ✅ FILE FIELD
  final String? videoUrl;

  final int durationMinutes;
  final int order;

  Lesson({
    required this.id,
    required this.title,
    required this.content,
    this.videoUrl,
    required this.durationMinutes,
    required this.order,
  });

  factory Lesson.fromJson(Map<String, dynamic> json) {
    return Lesson(
      id: JsonUtils.parseInt(json['id']),
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      videoUrl: json['video_url'], // ✅ FIXED
      durationMinutes: JsonUtils.parseInt(json['duration_minutes']),
      order: JsonUtils.parseInt(json['order']),
    );
  }
}


class LessonProgress {
  final int id;
  final String lessonTitle;
  final bool completed;
  final int timeSpentMinutes;

  LessonProgress({
    required this.id,
    required this.lessonTitle,
    required this.completed,
    required this.timeSpentMinutes,
  });

  factory LessonProgress.fromJson(Map<String, dynamic> json) {
    return LessonProgress(
      id: JsonUtils.parseInt(json['id']),
      lessonTitle: json['lesson_title'] ?? '',
      completed: json['completed'] ?? false,
      timeSpentMinutes: JsonUtils.parseInt(json['time_spent_minutes']),
    );
  }
}