import 'package:flutter/material.dart';
import '../../models/quiz_submission.dart';

class QuizResultScreen extends StatelessWidget {
  final QuizSubmission submission;

  const QuizResultScreen({super.key, required this.submission});

  @override
  Widget build(BuildContext context) {
    final percentage = submission.score;
    final passed = submission.passed;
    final color = passed ? Colors.green : Colors.red;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Result'),
        automaticallyImplyLeading: false,
        backgroundColor: color,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 32),

            // Big result icon + ring
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 140,
                  height: 140,
                  child: CircularProgressIndicator(
                    value: percentage / 100,
                    strokeWidth: 12,
                    backgroundColor: color.withOpacity(0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    passed ? Icons.celebration : Icons.sentiment_dissatisfied,
                    size: 60,
                    color: color,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Congrats / Try again text
            Text(
              passed ? 'Congratulations!' : 'Better luck next time!',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              passed ? 'You passed the quiz!' : 'You can retake to improve',
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),

            const SizedBox(height: 40),

            // Score card
            Card(
              elevation: 6,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      '${percentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    Text(
                      'Your Score',
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Details section
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildDetailRow('Quiz', submission.quizTitle, Icons.quiz),
                    const Divider(height: 24),
                    _buildDetailRow('Course', submission.courseTitle, Icons.book),
                    const Divider(height: 24),
                    _buildDetailRow('Total Marks', '${submission.totalMarks}', Icons.grade),
                    if (submission.timeTakenMinutes != null) ...[
                      const Divider(height: 24),
                      _buildDetailRow(
                        'Time Taken',
                        '${submission.timeTakenMinutes} minutes',
                        Icons.timer,
                      ),
                    ],
                    const Divider(height: 24),
                    _buildDetailRow(
                      'Status',
                      passed ? 'Passed' : 'Failed',
                      passed ? Icons.check_circle : Icons.cancel,
                      color: color,
                    ),
                    if (submission.submittedAt.isNotEmpty) ...[
                      const Divider(height: 24),
                      _buildDetailRow(
                        'Submitted',
                        submission.submittedAt,
                        Icons.calendar_today,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 40),

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.popUntil(context, (route) => route.isFirst);
                    },
                    icon: const Icon(Icons.home),
                    label: const Text('Dashboard'),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // Optional: Share result logic here
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Share feature coming soon!')),
                      );
                    },
                    icon: const Icon(Icons.share),
                    label: const Text('Share Result'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            if (!passed)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context); // Go back to quiz screen to retake
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retake Quiz'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Colors.orange, width: 2),
                    foregroundColor: Colors.orange,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon, {Color? color}) {
    return Row(
      children: [
        Icon(icon, color: color ?? Colors.grey[600], size: 28),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
              const SizedBox(height: 4),
              Text(
                value.isEmpty ? 'N/A' : value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}