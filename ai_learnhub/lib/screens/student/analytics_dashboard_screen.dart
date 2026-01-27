import 'package:flutter/material.dart';
import 'package:ai_learnhub/models/analytics.dart';
import 'package:ai_learnhub/services/analytics_service.dart';

class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AnalyticsDashboardScreen> createState() => _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  bool _isLoading = true;
  StudentAnalytics? _analytics;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final analytics = await AnalyticsService.getStudentAnalytics();
      setState(() {
        _analytics = analytics;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Learning Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAnalytics,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 60, color: Colors.red),
                      const SizedBox(height: 16),
                      Text('Error: $_error'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadAnalytics,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _analytics == null
                  ? const Center(child: Text('No analytics data available'))
                  : RefreshIndicator(
                      onRefresh: _loadAnalytics,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildOverviewCards(),
                            const SizedBox(height: 24),
                            _buildWeakAreasSection(),
                            const SizedBox(height: 24),
                            _buildTopicPerformanceSection(),
                            const SizedBox(height: 24),
                            _buildLearningPatternSection(),
                            const SizedBox(height: 24),
                            _buildRecentQuizzesSection(),
                          ],
                        ),
                      ),
                    ),
    );
  }

  Widget _buildOverviewCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Overview',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Quizzes Taken',
                _analytics!.totalQuizzesTaken.toString(),
                Icons.quiz,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Avg Score',
                '${_analytics!.overallAverageScore.toStringAsFixed(1)}%',
                Icons.grade,
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Time Spent',
                '${(_analytics!.totalTimeSpent / 60).toStringAsFixed(1)}h',
                Icons.access_time,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Weak Areas',
                _analytics!.weakAreas.length.toString(),
                Icons.warning,
                Colors.red,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeakAreasSection() {
    if (_analytics!.weakAreas.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Areas Need Improvement',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () {
                Navigator.pushNamed(context, '/recommendations');
              },
              child: const Text('Get Help'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._analytics!.weakAreas.map((topic) => _buildWeakAreaCard(topic)),
      ],
    );
  }

  Widget _buildWeakAreaCard(TopicPerformance topic) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.red.withOpacity(0.05),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.red[700], size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    topic.topicName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildTopicStat('Avg Score', '${topic.averageScore.toStringAsFixed(1)}%'),
                _buildTopicStat('Attempts', topic.totalAttempts.toString()),
                _buildTopicStat('Time', '${topic.totalTimeSpent}m'),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: topic.averageScore / 100,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(
                topic.averageScore < 50 ? Colors.red : Colors.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopicStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildTopicPerformanceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Topic Performance',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ..._analytics!.topicPerformances.map((topic) => _buildTopicPerformanceCard(topic)),
      ],
    );
  }

  Widget _buildTopicPerformanceCard(TopicPerformance topic) {
    Color scoreColor;
    if (topic.averageScore >= 80) {
      scoreColor = Colors.green;
    } else if (topic.averageScore >= 60) {
      scoreColor = Colors.orange;
    } else {
      scoreColor = Colors.red;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: scoreColor.withOpacity(0.2),
          child: Text(
            '${topic.averageScore.toInt()}',
            style: TextStyle(color: scoreColor, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(topic.topicName),
        subtitle: Text('${topic.totalAttempts} attempts • ${topic.totalTimeSpent}m'),
        trailing: Chip(
          label: Text(
            topic.difficultyLevel.toUpperCase(),
            style: const TextStyle(fontSize: 10),
          ),
          backgroundColor: _getDifficultyColor(topic.difficultyLevel),
        ),
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green.withOpacity(0.2);
      case 'hard':
        return Colors.red.withOpacity(0.2);
      default:
        return Colors.orange.withOpacity(0.2);
    }
  }

  Widget _buildLearningPatternSection() {
    final pattern = _analytics!.learningPattern;
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your Learning Pattern',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildPatternRow(
              Icons.wb_sunny,
              'Preferred Time',
              pattern.preferredTimeOfDay,
            ),
            _buildPatternRow(
              Icons.timer,
              'Avg Session',
              '${pattern.averageSessionDuration.toInt()} min',
            ),
            _buildPatternRow(
              Icons.calendar_today,
              'Sessions/Week',
              pattern.sessionsPerWeek.toString(),
            ),
            _buildPatternRow(
              Icons.speed,
              'Learning Pace',
              pattern.learningPace,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatternRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: Colors.grey[600])),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentQuizzesSection() {
    if (_analytics!.recentQuizzes.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Quizzes',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ..._analytics!.recentQuizzes.take(5).map((quiz) => _buildQuizCard(quiz)),
      ],
    );
  }

  Widget _buildQuizCard(QuizScore quiz) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: quiz.percentage >= 70 ? Colors.green : Colors.orange,
          child: Text(
            '${quiz.percentage.toInt()}%',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ),
        title: Text(quiz.quizTitle),
        subtitle: Text(
          '${quiz.topicName} • ${quiz.timeSpentMinutes}m • ${_formatDate(quiz.completedAt)}',
        ),
        trailing: Text(
          '${quiz.score}/${quiz.totalQuestions}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}