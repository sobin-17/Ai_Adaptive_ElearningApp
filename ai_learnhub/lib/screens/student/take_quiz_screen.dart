import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../config.dart';
import '../../services/analytics_service.dart'; // ← ADD THIS IMPORT
import 'quiz_result_screen.dart';

class TakeQuizScreen extends StatefulWidget {
  final int quizId;
  final String quizTitle;

  const TakeQuizScreen({
    super.key,
    required this.quizId,
    required this.quizTitle,
  });

  @override
  State<TakeQuizScreen> createState() => _TakeQuizScreenState();
}

class _TakeQuizScreenState extends State<TakeQuizScreen> {
  bool _isLoading = true;
  bool _isSubmitting = false;
  Map<String, dynamic>? _quiz;
  List<dynamic> _questions = [];
  Map<int, String> _answers = {}; // questionId -> 'A'/'B'/'C'/'D'
  int _currentIndex = 0;

  Timer? _timer;
  int _secondsLeft = 0;
  DateTime? _startTime;

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadQuiz() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.trim().isEmpty) {
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
        return;
      }

      // Step 1: Check if already passed (prevents retake)
      final historyRes = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/student/quizzes/${widget.quizId}/submission/"),
        headers: {"Authorization": "Token $token"},
      );

      if (historyRes.statusCode == 200) {
        final history = jsonDecode(historyRes.body);
        if (history['passed'] == true) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('You have already passed this quiz!'),
                backgroundColor: Colors.green,
              ),
            );
            Navigator.pop(context);
          }
          return;
        }
      }

      // Step 2: Load quiz details
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/student/quizzes/${widget.quizId}/"),
        headers: {"Authorization": "Token $token"},
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        throw Exception('Failed to load quiz (code: ${response.statusCode})');
      }

      final data = jsonDecode(response.body);

      if (!mounted) return;
      setState(() {
        _quiz = data;
        _questions = data['questions'] as List? ?? [];
        _secondsLeft = ((data['duration_minutes'] as num?)?.toInt() ?? 30) * 60;
        _startTime = DateTime.now();
        _isLoading = false;
      });

      if (_questions.isNotEmpty) _startTimer();
    } catch (e) {
      debugPrint('Quiz load error: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading quiz: $e'), backgroundColor: Colors.red),
        );
        Navigator.pop(context);
      }
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        timer.cancel();
        if (mounted) _autoSubmit();
      }
    });
  }

  Future<void> _autoSubmit() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Time is up! Submitting...'), backgroundColor: Colors.orange),
    );
    await _submitQuiz();
  }

  Future<void> _submitQuiz() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      // Calculate time taken
      final timeTaken = DateTime.now().difference(_startTime ?? DateTime.now()).inMinutes.clamp(1, 999);

      // Submit quiz to main endpoint
      final response = await http.post(
        Uri.parse("${ApiConfig.baseUrl}/api/student/quizzes/${widget.quizId}/submit/"),
        headers: {
          "Authorization": "Token $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          'answers': _answers.map((k, v) => MapEntry(k.toString(), v)),
          'time_taken_minutes': timeTaken,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final submission = data['submission'];
        
        // ============================================
        // 🔥 TRACK ANALYTICS AUTOMATICALLY
        // ============================================
        _trackQuizAnalytics(submission, timeTaken);
        
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => QuizResultScreen(submission: submission),
          ),
        );
      } else {
        throw Exception('Submit failed: ${response.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submission failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Track quiz attempt for analytics (non-blocking)
  void _trackQuizAnalytics(Map<String, dynamic> submission, int timeTaken) {
    // Calculate correct answers from submission
    final score = (submission['score'] as num?)?.toDouble() ?? 0.0;
    final totalQuestions = _questions.length;
    final correctAnswers = ((score / 100) * totalQuestions).round();
    
    debugPrint('🎯 Tracking analytics: quiz=${widget.quizId}, score=$correctAnswers/$totalQuestions, time=${timeTaken}min');
    
    // Track in background (doesn't block navigation)
    AnalyticsService.trackQuizAttempt(
      quizId: widget.quizId,
      score: correctAnswers,
      totalQuestions: totalQuestions,
      timeSpentMinutes: timeTaken,
    ).then((success) {
      if (success) {
        debugPrint('✅ Analytics tracked successfully');
      } else {
        debugPrint('⚠️ Analytics tracking failed (non-critical)');
      }
    }).catchError((error) {
      debugPrint('⚠️ Analytics error (non-critical): $error');
    });
  }

  void _selectAnswer(String option) {
    setState(() {
      final qId = _questions[_currentIndex]['id'] as int?;
      if (qId == null) return;

      if (_answers[qId] == option) {
        _answers.remove(qId); // Allow deselect
      } else {
        _answers[qId] = option;
      }
    });
  }

  void _next() {
    if (_currentIndex < _questions.length - 1) {
      setState(() => _currentIndex++);
    }
  }

  void _previous() {
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
    }
  }

  String _formatTime(int s) {
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.quizTitle)),
        body: const Center(child: Text('No questions available')),
      );
    }

    final q = _questions[_currentIndex];
    final selected = _answers[q['id'] as int? ?? 0];

    return WillPopScope(
      onWillPop: () async {
        final exit = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Exit Quiz?'),
            content: const Text('Your answers will be lost.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Stay')),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Exit', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        );
        return exit ?? false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.quizTitle),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _secondsLeft <= 300 ? Colors.red : Colors.blueGrey[800],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.timer, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      _formatTime(_secondsLeft),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            LinearProgressIndicator(
              value: (_currentIndex + 1) / _questions.length,
              minHeight: 8,
              backgroundColor: Colors.grey[300],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${_currentIndex + 1} / ${_questions.length}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${_answers.length} answered',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      elevation: 3,
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          q['question_text']?.toString() ?? 'Question not available',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (q['option_a']?.toString().isNotEmpty == true) _buildOption('A', q['option_a'], selected),
                    const SizedBox(height: 12),
                    if (q['option_b']?.toString().isNotEmpty == true) _buildOption('B', q['option_b'], selected),
                    const SizedBox(height: 12),
                    if (q['option_c']?.toString().isNotEmpty == true) _buildOption('C', q['option_c'], selected),
                    const SizedBox(height: 12),
                    if (q['option_d']?.toString().isNotEmpty == true) _buildOption('D', q['option_d'], selected),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, -5))],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    if (_currentIndex > 0)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _previous,
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Previous'),
                        ),
                      ),
                    if (_currentIndex > 0) const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: _currentIndex < _questions.length - 1
                          ? ElevatedButton.icon(
                              onPressed: _next,
                              icon: const Icon(Icons.arrow_forward),
                              label: const Text('Next'),
                            )
                          : ElevatedButton.icon(
                              onPressed: _isSubmitting ? null : _submitQuiz,
                              icon: _isSubmitting
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.send),
                              label: Text(_isSubmitting ? 'Submitting...' : 'Submit Quiz'),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOption(String label, dynamic text, String? selected) {
    final isSelected = selected == label;
    final optionText = text?.toString() ?? '';

    if (optionText.isEmpty) return const SizedBox.shrink();

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _selectAnswer(label),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).primaryColor.withOpacity(0.15) : Colors.grey[50],
          border: Border.all(
            color: isSelected ? Theme.of(context).primaryColor : Colors.grey[300]!,
            width: isSelected ? 2.5 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: isSelected ? Theme.of(context).primaryColor : Colors.grey[300],
              child: Text(
                label,
                style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                optionText,
                style: TextStyle(fontSize: 16, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal),
              ),
            ),
            if (isSelected) Icon(Icons.check_circle, color: Theme.of(context).primaryColor),
          ],
        ),
      ),
    );
  }
}