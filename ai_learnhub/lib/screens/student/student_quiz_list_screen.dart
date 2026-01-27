import 'package:ai_learnhub/models/quiz_submission.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../config.dart';
import '../../services/quiz_service.dart';
import 'quiz_screen.dart';

class StudentQuizListScreen extends StatefulWidget {
  final int courseId;
  final String courseTitle;

  const StudentQuizListScreen({
    super.key,
    required this.courseId,
    required this.courseTitle,
  });

  @override
  State<StudentQuizListScreen> createState() => _StudentQuizListScreenState();
}

class _StudentQuizListScreenState extends State<StudentQuizListScreen> {
  bool _isLoading = true;
  List<dynamic> _quizzes = [];

  /// quizId → QuizSubmission
  final Map<int, QuizSubmission> _submissions = {};

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadQuizzes();
  }

  int? _safeInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  bool _isPassed(QuizSubmission? submission) {
    return submission?.passed ?? false;
  }

  Future<void> _loadQuizzes() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      if (token == null) {
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
        return;
      }

      /// 1️⃣ Load quizzes
      final quizResponse = await http.get(
        Uri.parse(
          "${ApiConfig.baseUrl}/api/instructor/courses/${widget.courseId}/quizzes/",
        ),
        headers: {"Authorization": "Token $token"},
      );

      if (quizResponse.statusCode != 200) {
        setState(() {
          _errorMessage = "Failed to load quizzes";
          _isLoading = false;
        });
        return;
      }

      final quizData = jsonDecode(quizResponse.body);
      final List quizzes = quizData['quizzes'] ?? [];

      /// 2️⃣ Load quiz history
      final historyResponse = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/student/quiz-history/"),
        headers: {"Authorization": "Token $token"},
      );

      final Map<int, QuizSubmission> latestSubmissions = {};

      if (historyResponse.statusCode == 200) {
        final history = jsonDecode(historyResponse.body);
        final List submissions = history['submissions'] ?? [];

        for (final json in submissions) {
  final submission = QuizSubmission.fromJson(json);

  final quizId = submission.quizId; // ✅ DIRECT FROM BACKEND

  latestSubmissions[quizId] = submission;
}

      }

      setState(() {
        _quizzes = quizzes;
        _submissions.clear();
        _submissions.addAll(latestSubmissions);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = "Something went wrong";
        _isLoading = false;
      });
    }
  }

  Future<void> _startQuiz(int quizId, int questionCount) async {
    if (questionCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No questions in this quiz')),
      );
      return;
    }

    if (_isPassed(_submissions[quizId])) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quiz already completed ✓'),
          backgroundColor: Colors.green,
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => QuizScreen(quizId: quizId)),
    );

    if (mounted) _loadQuizzes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.courseTitle} - Quizzes'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : Column(
                  children: [
                    /// 🔥 ADAPTIVE QUIZ BUTTON
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.auto_awesome),
                          label: const Text("Adaptive Quiz"),
                          onPressed: () async {
                            try {
                              final quizId =
                                  await QuizService.generateAdaptiveQuiz();

                              if (quizId == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      '🎉 No weak topics found. Adaptive quiz not required!',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                                return;
                              }

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      QuizScreen(quizId: quizId),
                                ),
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(e.toString()),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ),

                    /// 📋 QUIZ LIST
                    Expanded(
                      child: _quizzes.isEmpty
                          ? const Center(child: Text('No quizzes available'))
                          : RefreshIndicator(
                              onRefresh: _loadQuizzes,
                              child: ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: _quizzes.length,
                                itemBuilder: (context, index) {
                                  final quiz = _quizzes[index];
                                  final quizId = _safeInt(quiz['id']);
                                  if (quizId == null) return const SizedBox();

                                  final passed =
                                      _isPassed(_submissions[quizId]);

                                  return Card(
                                    margin:
                                        const EdgeInsets.only(bottom: 16),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            quiz['title'] ??
                                                'Untitled Quiz',
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          ElevatedButton(
                                            onPressed: passed
                                                ? null
                                                : () => _startQuiz(
                                                      quizId,
                                                      quiz['question_count'] ??
                                                          0,
                                                    ),
                                            child: Text(
                                              passed
                                                  ? 'Completed ✓'
                                                  : 'Start Quiz',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                ),
    );
  }
}
