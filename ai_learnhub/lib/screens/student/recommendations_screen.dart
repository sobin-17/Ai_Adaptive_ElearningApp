import 'package:ai_learnhub/models/analytics.dart';
import 'package:ai_learnhub/services/analytics_service.dart';
import 'package:flutter/material.dart';
//import '../models/analytics.dart';           // ← Relative path from screens/
//import '../services/analytics_service.dart'; // ← Relative path from screens/

class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  bool _isLoading = true;
  List<ContentRecommendation> _recommendations = [];
  List<TopicPerformance> _weakAreas = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final recommendations = await AnalyticsService.getRecommendations();
      final weakAreas = await AnalyticsService.getWeakAreas();

      setState(() {
        _recommendations = recommendations;
        _weakAreas = weakAreas;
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
        title: const Text('Personalized Recommendations'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorView()
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_weakAreas.isNotEmpty) _buildWeakAreasSection(),
                        const SizedBox(height: 24),
                        _buildRecommendationsSection(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildWeakAreasSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange[800]),
                const SizedBox(width: 12),
                Text(
                  'Areas to Focus On',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange[900],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _weakAreas.map((area) => _buildWeakChip(area)).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeakChip(TopicPerformance area) {
    return Chip(
      avatar: CircleAvatar(
        backgroundColor: Colors.orange[700],
        child: Text(
          '${area.averageScore.toInt()}%',
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ),
      label: Text(area.topicName),
      backgroundColor: Colors.orange[100],
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
  }

  Widget _buildRecommendationsSection() {
    if (_recommendations.isEmpty) return _buildEmptyRecommendations();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recommended Lessons',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ..._recommendations.map((rec) => _buildRecommendationCard(rec)),
      ],
    );
  }

  Widget _buildRecommendationCard(ContentRecommendation rec) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          // Navigate to lesson
          Navigator.pushNamed(context, '/lesson-detail', arguments: rec.lessonId);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      rec.lessonTitle,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getRelevanceColor(rec.relevanceScore),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${(rec.relevanceScore * 100).toInt()}% match',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                rec.courseTitle,
                style: TextStyle(fontSize: 14, color: Colors.grey[700]),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  rec.recommendationReason,
                  style: TextStyle(fontSize: 14, color: Colors.blue[900]),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildSmallChip(Icons.topic, rec.topicName),
                  const SizedBox(width: 12),
                  _buildSmallChip(Icons.speed, rec.difficultyLevel.toUpperCase()),
                  const SizedBox(width: 12),
                  _buildSmallChip(Icons.timer, '${rec.estimatedDuration}m'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSmallChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.grey[700]),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  Color _getRelevanceColor(double score) {
    if (score >= 0.85) return Colors.green[700]!;
    if (score >= 0.65) return Colors.blue[700]!;
    if (score >= 0.45) return Colors.orange[700]!;
    return Colors.grey[700]!;
  }

  Widget _buildEmptyRecommendations() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline_rounded, size: 80, color: Colors.green[300]),
            const SizedBox(height: 24),
            const Text(
              "You're Doing Great!",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              "No specific recommendations right now.\nKeep up the excellent work!",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 80, color: Colors.red[400]),
            const SizedBox(height: 24),
            Text(
              'Something went wrong',
              style: TextStyle(fontSize: 22, color: Colors.red[700]),
            ),
            const SizedBox(height: 12),
            Text(_error ?? 'Please try again later', textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}