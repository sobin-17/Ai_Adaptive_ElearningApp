import 'package:flutter/material.dart';

class QuizProvider with ChangeNotifier {
  int _currentScore = 0;
  List<Map<String, dynamic>> _quizHistory = [];

  int get currentScore => _currentScore;
  List<Map<String, dynamic>> get quizHistory => _quizHistory;

  void submitQuiz(int score, int total) {
    _currentScore = score;
    _quizHistory.add({
      'score': score,
      'total': total,
      'timestamp': DateTime.now(),
    });
    notifyListeners();
  }

  void resetScore() {
    _currentScore = 0;
    notifyListeners();
  }
}