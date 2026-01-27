import 'package:ai_learnhub/services/student_quiz_service.dart';
import 'package:flutter/material.dart';

class QuizAttemptScreen extends StatefulWidget {
  final int quizId;
  const QuizAttemptScreen({required this.quizId});

  @override
  State<QuizAttemptScreen> createState() => _QuizAttemptScreenState();
}

class _QuizAttemptScreenState extends State<QuizAttemptScreen> {
  int currentIndex = 0;
  List questions = [];
  Map<int, int> answers = {};

  @override
  void initState() {
    super.initState();
    loadQuestions();
  }

  Future<void> loadQuestions() async {
    // GET /api/student/quizzes/{id}/questions/
  }

  void submitQuiz() async {
    await StudentQuizService.submitQuiz({
      "quiz_id": widget.quizId,
      "answers": answers,
      "time_spent_minutes": 12
    });

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Quiz submitted successfully")),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final q = questions[currentIndex];

    return Scaffold(
      appBar: AppBar(title: const Text("Quiz")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(q['question'], style: const TextStyle(fontSize: 18)),
            ...List.generate(4, (i) {
              return RadioListTile(
                value: i,
                groupValue: answers[q['id']],
                title: Text(q['options'][i]),
                onChanged: (v) {
                  setState(() => answers[q['id']] = v as int);
                },
              );
            }),
            ElevatedButton(
              onPressed: submitQuiz,
              child: const Text("Submit Quiz"),
            ),
          ],
        ),
      ),
    );
  }
}
