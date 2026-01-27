class Enrollment {
  final int id;
  final int courseId;
  final String courseTitle;
  final String courseDescription;
  final String instructorName;
  final DateTime? enrolledAt;
  final int totalLessons;
  final int completedLessons;
  final double progress;
  final int studentCount;
  final DateTime? lastAccessed;

  Enrollment({
    required this.id,
    required this.courseId,
    required this.courseTitle,
    required this.courseDescription,
    required this.instructorName,
    this.enrolledAt,
    required this.totalLessons,
    required this.completedLessons,
    required this.progress,
    required this.studentCount,
    this.lastAccessed,
  });

  factory Enrollment.fromJson(Map<String, dynamic> json) {
    // Helper functions for safe parsing
    int parseInt(dynamic value, [int defaultValue = 0]) {
      if (value == null) return defaultValue;
      if (value is int) return value;
      if (value is String) return int.tryParse(value) ?? defaultValue;
      if (value is double) return value.toInt();
      return defaultValue;
    }

    double parseDouble(dynamic value, [double defaultValue = 0.0]) {
      if (value == null) return defaultValue;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    // Handle progress - it comes as 0.0 to 1.0 from backend
    double progressValue = parseDouble(json['progress']);
    // If it's a percentage (> 1), convert to decimal
    if (progressValue > 1) {
      progressValue = progressValue / 100.0;
    }

    return Enrollment(
      id: parseInt(json['id']),
      courseId: parseInt(json['id']), // Use course id as courseId
      courseTitle: json['title']?.toString() ?? 'Unknown Course',
      courseDescription: json['description']?.toString() ?? '',
      instructorName: json['instructor_name']?.toString() ?? 'Unknown',
      enrolledAt: json['enrolled_at'] != null 
          ? DateTime.parse(json['enrolled_at']) 
          : null,
      totalLessons: parseInt(json['total_lessons']),
      completedLessons: parseInt(json['completed_lessons']),
      progress: progressValue,
      studentCount: parseInt(json['student_count']),
      lastAccessed: json['last_accessed'] != null 
          ? DateTime.parse(json['last_accessed']) 
          : null,
    );
  }

  // Helper getters
  int get progressPercentage => (progress * 100).round();
  
  String get progressText {
    return '$completedLessons of $totalLessons lessons';
  }

  bool get isCompleted => completedLessons >= totalLessons && totalLessons > 0;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'course_id': courseId,
      'title': courseTitle,
      'description': courseDescription,
      'instructor_name': instructorName,
      'enrolled_at': enrolledAt?.toIso8601String(),
      'total_lessons': totalLessons,
      'completed_lessons': completedLessons,
      'progress': progress,
      'student_count': studentCount,
      'last_accessed': lastAccessed?.toIso8601String(),
    };
  }
}