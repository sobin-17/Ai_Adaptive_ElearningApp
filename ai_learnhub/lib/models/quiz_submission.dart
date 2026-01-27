class QuizSubmission {
  final int id;
  final int quizId; // ✅ ADD
  final String quizTitle;
  final String courseTitle;
  final double score;
  final int totalMarks;
  final bool passed;
  final String submittedAt;
  final int? timeTakenMinutes;

  QuizSubmission({
    required this.id,
    required this.quizId,
    required this.quizTitle,
    required this.courseTitle,
    required this.score,
    required this.totalMarks,
    required this.passed,
    required this.submittedAt,
    this.timeTakenMinutes,
  });

  factory QuizSubmission.fromJson(Map<String, dynamic> json) {
    return QuizSubmission(
      id: json['id'],
      quizId: json['quiz_id'], // ✅ FIX
      quizTitle: json['quiz_title'] ?? '',
      courseTitle: json['course_title'] ?? '',
      score: (json['score'] ?? 0).toDouble(),
      totalMarks: json['total_marks'] ?? 0,
      passed: json['passed'] ?? false,
      submittedAt: json['submitted_at'] ?? '',
      timeTakenMinutes: json['time_taken_minutes'],
    );
  }
}
