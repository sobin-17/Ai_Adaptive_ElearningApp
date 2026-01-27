// lib/models/analytics.dart

class StudentAnalytics {
  final int totalQuizzesTaken;
  final double overallAverageScore;
  final int totalTimeSpent; // in minutes
  final List<TopicPerformance> topicPerformances;
  final List<TopicPerformance> weakAreas;
  final LearningPattern learningPattern;
  final List<QuizScore> recentQuizzes;

  StudentAnalytics({
    required this.totalQuizzesTaken,
    required this.overallAverageScore,
    required this.totalTimeSpent,
    required this.topicPerformances,
    required this.weakAreas,
    required this.learningPattern,
    required this.recentQuizzes,
  });

  factory StudentAnalytics.fromJson(Map<String, dynamic> json) {
    return StudentAnalytics(
      totalQuizzesTaken: json['total_quizzes_taken'] ?? 0,
      overallAverageScore: (json['overall_average_score'] ?? 0.0).toDouble(),
      totalTimeSpent: json['total_time_spent'] ?? 0,
      topicPerformances: (json['topic_performances'] as List<dynamic>? ?? [])
          .map((e) => TopicPerformance.fromJson(e))
          .toList(),
      weakAreas: (json['weak_areas'] as List<dynamic>? ?? [])
          .map((e) => TopicPerformance.fromJson(e))
          .toList(),
      learningPattern: LearningPattern.fromJson(
        json['learning_pattern'] ?? {},
      ),
      recentQuizzes: (json['recent_quizzes'] as List<dynamic>? ?? [])
          .map((e) => QuizScore.fromJson(e))
          .toList(),
    );
  }
}

class TopicPerformance {
  final int topicId;
  final String topicName;
  final double averageScore;
  final int totalAttempts;
  final int totalTimeSpent; // in minutes
  final String difficultyLevel;

  TopicPerformance({
    required this.topicId,
    required this.topicName,
    required this.averageScore,
    required this.totalAttempts,
    required this.totalTimeSpent,
    required this.difficultyLevel,
  });

  factory TopicPerformance.fromJson(Map<String, dynamic> json) {
    return TopicPerformance(
      topicId: json['topic_id'] ?? 0,
      topicName: json['topic_name'] ?? 'Unknown',
      averageScore: (json['average_score'] ?? 0.0).toDouble(),
      totalAttempts: json['total_attempts'] ?? 0,
      totalTimeSpent: json['total_time_spent'] ?? 0,
      difficultyLevel: json['difficulty_level'] ?? 'medium',
    );
  }
}

class LearningPattern {
  final String preferredTimeOfDay;
  final double averageSessionDuration; // in minutes
  final int sessionsPerWeek;
  final String learningPace;

  LearningPattern({
    required this.preferredTimeOfDay,
    required this.averageSessionDuration,
    required this.sessionsPerWeek,
    required this.learningPace,
  });

  factory LearningPattern.fromJson(Map<String, dynamic> json) {
    return LearningPattern(
      preferredTimeOfDay: json['preferred_time_of_day'] ?? 'Not determined',
      averageSessionDuration: (json['average_session_duration'] ?? 0.0).toDouble(),
      sessionsPerWeek: json['sessions_per_week'] ?? 0,
      learningPace: json['learning_pace'] ?? 'moderate',
    );
  }
}

class QuizScore {
  final int quizId;
  final String quizTitle;
  final String topicName;
  final int score;
  final int totalQuestions;
  final double percentage;
  final int timeSpentMinutes;
  final DateTime completedAt;

  QuizScore({
    required this.quizId,
    required this.quizTitle,
    required this.topicName,
    required this.score,
    required this.totalQuestions,
    required this.percentage,
    required this.timeSpentMinutes,
    required this.completedAt,
  });

  factory QuizScore.fromJson(Map<String, dynamic> json) {
    return QuizScore(
      quizId: json['quiz_id'] ?? 0,
      quizTitle: json['quiz_title'] ?? 'Quiz',
      topicName: json['topic_name'] ?? 'Unknown',
      score: json['score'] ?? 0,
      totalQuestions: json['total_questions'] ?? 0,
      percentage: (json['percentage'] ?? 0.0).toDouble(),
      timeSpentMinutes: json['time_spent_minutes'] ?? 0,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'])
          : DateTime.now(),
    );
  }
}

class ContentRecommendation {
  final int lessonId;
  final String lessonTitle;
  final String courseTitle;
  final String topicName;
  final String difficultyLevel;
  final int estimatedDuration;
  final double relevanceScore;
  final String recommendationReason;

  ContentRecommendation({
    required this.lessonId,
    required this.lessonTitle,
    required this.courseTitle,
    required this.topicName,
    required this.difficultyLevel,
    required this.estimatedDuration,
    required this.relevanceScore,
    required this.recommendationReason,
  });

  factory ContentRecommendation.fromJson(Map<String, dynamic> json) {
    return ContentRecommendation(
      lessonId: json['lesson_id'] ?? 0,
      lessonTitle: json['lesson_title'] ?? 'Lesson',
      courseTitle: json['course_title'] ?? 'Course',
      topicName: json['topic_name'] ?? 'Topic',
      difficultyLevel: json['difficulty_level'] ?? 'medium',
      estimatedDuration: json['estimated_duration'] ?? 30,
      relevanceScore: (json['relevance_score'] ?? 0.5).toDouble(),
      recommendationReason: json['recommendation_reason'] ?? 'Recommended for you',
    );
  }
}