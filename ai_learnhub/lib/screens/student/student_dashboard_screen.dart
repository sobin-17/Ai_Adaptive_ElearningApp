// lib/screens/student/student_dashboard_screen.dart
// Complete dashboard file with FIXED recommendations - Copy this entire file

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../config.dart';
import '../../models/enrollment.dart';
import '../../models/analytics.dart'; // ← ADD THIS
import '../../services/enrollment_service.dart';
import '../../services/analytics_service.dart'; // ← ADD THIS
import 'student_courses_screen.dart';
import 'course_detail_screen.dart';
import 'student_quiz_list_screen.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  int _currentIndex = 0;
  String userName = "Student";
  String initials = "S";

  // Data holders
  List<Enrollment> _enrolledCourses = [];
  Map<String, dynamic> _stats = {
    'total_courses': 0,
    'total_hours': 0,
    'completed_quizzes': 0,
    'average_progress': 0.0,
  };
  List<Map<String, dynamic>> _recentActivity = [];
  List<ContentRecommendation> _recommendations = []; // ← CHANGED THIS

  // Loading states (independent for each section)
  bool _isLoadingEnrollments = true;
  bool _isLoadingStats = true;
  bool _isLoadingRecommendations = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    fetchProfile();
    _loadEnrollments();
    _loadStats();
    _loadRecommendations();
  }

  Future<void> fetchProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token")?.trim();

      if (token == null || token.isEmpty) {
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
        return;
      }

      print("Fetching profile with token...");
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/auth/profile/"),
        headers: {"Authorization": "Token $token"},
      ).timeout(const Duration(seconds: 10));

      print("Profile status: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          userName = data["name"] ?? data["username"] ?? "Student";
          initials = _getInitials(userName);
        });
        print("Profile loaded: $userName");
      } else if (response.statusCode == 401) {
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
      } else {
        print("Profile error: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      print("Profile fetch error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to load profile")),
        );
      }
    }
  }

  String _getInitials(String name) {
    if (name.isEmpty) return "";
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Future<void> _loadEnrollments() async {
    setState(() => _isLoadingEnrollments = true);
    try {
      print("Loading enrolled courses...");
      final enrollments = await EnrollmentService.getEnrolledCourses();
      if (mounted) {
        setState(() {
          _enrolledCourses = enrollments;
          _isLoadingEnrollments = false;
        });
        print("Enrolled courses loaded: ${_enrolledCourses.length}");
      }
    } catch (e) {
      print("Enrollments error: $e");
      if (mounted) {
        setState(() => _isLoadingEnrollments = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to load courses: $e")),
        );
      }
    }
  }

  Future<void> _loadStats() async {
    setState(() => _isLoadingStats = true);
    try {
      print("Loading stats...");
      final stats = await EnrollmentService.getEnrollmentStats();
      final activity = await EnrollmentService.getRecentActivity();
      if (mounted) {
        setState(() {
          _stats = stats;
          _recentActivity = activity;
          _isLoadingStats = false;
        });
        print("Stats loaded successfully");
      }
    } catch (e) {
      print("Stats error: $e");
      if (mounted) {
        setState(() => _isLoadingStats = false);
      }
    }
  }

  // ← FIXED THIS METHOD
  Future<void> _loadRecommendations() async {
    setState(() => _isLoadingRecommendations = true);
    try {
      print("🔍 Loading recommendations...");
      final data = await AnalyticsService.getRecommendations(); // ← CHANGED
      if (mounted) {
        setState(() {
          _recommendations = data;
          _isLoadingRecommendations = false;
        });
        print("✅ Recommendations loaded: ${_recommendations.length}");
      }
    } catch (e) {
      print("❌ Recommendation error: $e");
      if (mounted) {
        setState(() {
          _recommendations = [];
          _isLoadingRecommendations = false;
        });
      }
    }
  }

  Future<void> _refreshData() async {
    await Future.wait([
      _loadEnrollments(),
      _loadStats(),
      _loadRecommendations(),
    ]);
  }

  Future<void> logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  Widget _buildCurrentScreen() {
    switch (_currentIndex) {
      case 0:
        return _buildHomeScreen();
      case 1:
        return const StudentCoursesScreen();
      case 2:
        return _buildProgressScreen();
      case 3:
        return _buildProfileScreen();
      default:
        return _buildHomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        actions: [
          IconButton(icon: const Icon(Icons.notifications), onPressed: () {}),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => logout(context),
          ),
        ],
      ),
      body: _buildCurrentScreen(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.book), label: 'Courses'),
          BottomNavigationBarItem(icon: Icon(Icons.analytics), label: 'Progress'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  String _getAppBarTitle() {
    switch (_currentIndex) {
      case 0:
        return 'Dashboard';
      case 1:
        return 'My Courses';
      case 2:
        return 'Progress';
      case 3:
        return 'Profile';
      default:
        return 'Dashboard';
    }
  }

  // ===================== HOME SCREEN =====================
  Widget _buildHomeScreen() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Card
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      child: Text(
                        initials.isEmpty ? "--" : initials,
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName.isEmpty ? "Welcome!" : "Welcome back, $userName!",
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Continue your learning journey',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Quick Access
            const Text('Quick Access', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _buildQuickAccessCard('My Courses', Icons.book, Colors.blue, () => setState(() => _currentIndex = 1)),
                _buildQuickAccessCard('Analytics', Icons.analytics, Colors.teal, () => Navigator.pushNamed(context, '/analytics')),
                _buildQuickAccessCard('My Groups', Icons.group, Colors.green, () => Navigator.pushNamed(context, '/my-groups')),
                _buildQuickAccessCard('Doubt Solver', Icons.help_outline, Colors.orange, () => Navigator.pushNamed(context, '/doubt-solver')),
                _buildQuickAccessCard(
                  'Take Quiz',
                  Icons.quiz,
                  Colors.purple,
                  () {
                    if (_enrolledCourses.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enroll in a course first to take quizzes')),
                      );
                    } else if (_enrolledCourses.length == 1) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StudentQuizListScreen(
                            courseId: _enrolledCourses[0].courseId,
                            courseTitle: _enrolledCourses[0].courseTitle,
                          ),
                        ),
                      );
                    } else {
                      _showCourseSelectionDialog();
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Recommendations - FIXED THIS SECTION
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Recommended For You', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                if (_recommendations.isNotEmpty)
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/recommendations'),
                    child: const Text('View All'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _isLoadingRecommendations
                ? const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
                : _recommendations.isEmpty
                    ? Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Icon(Icons.lightbulb_outline, size: 48, color: Colors.grey[400]),
                              const SizedBox(height: 12),
                              Text(
                                'No recommendations yet',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[700]),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Complete quizzes to get personalized suggestions.',
                                style: TextStyle(color: Colors.grey[600]),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : SizedBox(
                        height: 180,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _recommendations.length,
                          itemBuilder: (context, index) {
                            final rec = _recommendations[index];
                            return Container(
                              width: 280,
                              margin: const EdgeInsets.only(right: 12),
                              child: Card(
                                elevation: 3,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Opening ${rec.lessonTitle}')),
                                    );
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
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: _getRelevanceColor(rec.relevanceScore),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                '${(rec.relevanceScore * 100).toInt()}%',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          rec.topicName,
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 13,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          rec.recommendationReason,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.blue[800],
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const Spacer(),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '${rec.estimatedDuration} mins',
                                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                                ),
                                              ],
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: _getDifficultyColor(rec.difficultyLevel),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                rec.difficultyLevel.toUpperCase(),
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

            const SizedBox(height: 20),

            // Enrolled Courses
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('My Enrolled Courses', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                if (_enrolledCourses.isNotEmpty)
                  TextButton(onPressed: () => setState(() => _currentIndex = 1), child: const Text('View All')),
              ],
            ),
            const SizedBox(height: 12),
            _isLoadingEnrollments
                ? const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
                : _enrolledCourses.isEmpty
                    ? Card(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(Icons.school_outlined, size: 60, color: Colors.grey[400]),
                                const SizedBox(height: 16),
                                Text('No enrolled courses yet', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
                                const SizedBox(height: 8),
                                ElevatedButton(onPressed: () => setState(() => _currentIndex = 1), child: const Text('Browse Courses')),
                              ],
                            ),
                          ),
                        ),
                      )
                    : Column(
                        children: _enrolledCourses.take(3).map((enrollment) => _buildEnrolledCourseCard(enrollment)).toList(),
                      ),
          ],
        ),
      ),
    );
  }

  // Course Selection Dialog for Take Quiz
  void _showCourseSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Course for Quiz'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _enrolledCourses.length,
            itemBuilder: (context, index) {
              final course = _enrolledCourses[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.withOpacity(0.2),
                    child: const Icon(Icons.quiz, color: Colors.blue),
                  ),
                  title: Text(
                    course.courseTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    course.instructorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StudentQuizListScreen(
                          courseId: course.courseId,
                          courseTitle: course.courseTitle,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ],
      ),
    );
  }

  Widget _buildEnrolledCourseCard(Enrollment enrollment) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CourseDetailScreen(courseId: enrollment.courseId)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(color: Colors.blue.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.book, size: 28, color: Colors.blue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(enrollment.courseTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        Text(enrollment.instructorName, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(enrollment.progressText, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  Text('${enrollment.progressPercentage}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: enrollment.progress,
                backgroundColor: Colors.grey[200],
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===================== PROGRESS SCREEN =====================
  Widget _buildProgressScreen() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Overall Progress', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _isLoadingStats
                        ? const Center(child: CircularProgressIndicator())
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildStatCard('Courses', '${_stats['total_courses'] ?? 0}', Icons.book, Colors.blue),
                              _buildStatCard('Hours', '${_stats['total_hours'] ?? 0}', Icons.access_time, Colors.green),
                              _buildStatCard('Quizzes', '${_stats['completed_quizzes'] ?? 0}', Icons.quiz, Colors.orange),
                            ],
                          ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            const Text('Course Progress', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _isLoadingEnrollments
                ? const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
                : _enrolledCourses.isEmpty
                    ? Card(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(Icons.school_outlined, size: 60, color: Colors.grey[400]),
                                const SizedBox(height: 16),
                                Text('No enrolled courses yet', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
                                const SizedBox(height: 8),
                                ElevatedButton(onPressed: () => setState(() => _currentIndex = 1), child: const Text('Browse Courses')),
                              ],
                            ),
                          ),
                        ),
                      )
                    : Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: _enrolledCourses.asMap().entries.map((entry) {
                              final index = entry.key;
                              final enrollment = entry.value;
                              return Column(
                                children: [
                                  if (index > 0) const Divider(height: 24),
                                  _buildProgressItem(enrollment.courseTitle, enrollment.progress, _getColorForProgress(enrollment.progress)),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
            if (_recentActivity.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('Recent Activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: _recentActivity.map((activity) {
                    return _buildActivityItem(
                      activity['title'] ?? 'Activity',
                      activity['time'] ?? 'Recently',
                      _getActivityIcon(activity['type']),
                      _getActivityColor(activity['type']),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getColorForProgress(double progress) {
    if (progress >= 0.75) return Colors.green;
    if (progress >= 0.5) return Colors.blue;
    if (progress >= 0.25) return Colors.orange;
    return Colors.red;
  }

  IconData _getActivityIcon(String? type) {
    switch (type) {
      case 'quiz':
        return Icons.check_circle;
      case 'lesson':
        return Icons.play_circle;
      case 'group':
        return Icons.group_add;
      default:
        return Icons.circle;
    }
  }

  Color _getActivityColor(String? type) {
    switch (type) {
      case 'quiz':
        return Colors.green;
      case 'lesson':
        return Colors.blue;
      case 'group':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  // ===================== PROFILE SCREEN =====================
  Widget _buildProfileScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    child: Text(initials.isEmpty ? "--" : initials, style: const TextStyle(fontSize: 32)),
                  ),
                  const SizedBox(height: 16),
                  Text(userName.isEmpty ? "Student" : userName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Student', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
                  const SizedBox(height: 16),
                  if (!_isLoadingEnrollments)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildProfileStat('${_enrolledCourses.length}', 'Courses'),
                        _buildProfileStat('${_stats['total_hours'] ?? 0}', 'Hours'),
                        _buildProfileStat('${_stats['completed_quizzes'] ?? 0}', 'Quizzes'),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: [
                _buildProfileOption('Edit Profile', Icons.edit, () => _showComingSoon('Edit Profile')),
                const Divider(height: 1),
                _buildProfileOption('Notifications', Icons.notifications, () => _showComingSoon('Notifications')),
                const Divider(height: 1),
                _buildProfileOption('Settings', Icons.settings, () => Navigator.pushNamed(context, '/settings'),),
                const Divider(height: 1),
                _buildProfileOption('Help & Support', Icons.help, () => _showComingSoon('Help & Support')),
                const Divider(height: 1),
                _buildProfileOption('About', Icons.info, () => _showComingSoon('About')),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => logout(context),
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)),
            ),
          ),
        ],
      ),
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$feature - Coming Soon')));
  }

  Widget _buildProfileStat(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 14)),
      ],
    );
  }

  // ===================== HELPER WIDGETS =====================
  Widget _buildQuickAccessCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: color),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressItem(String subject, double progress, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(subject, style: const TextStyle(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Text('${(progress * 100).toInt()}%'),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(value: progress, backgroundColor: Colors.grey[200], color: color, minHeight: 8, borderRadius: BorderRadius.circular(4)),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, size: 32, color: color),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 14)),
      ],
    );
  }

  Widget _buildActivityItem(String title, String time, IconData icon, Color color) {
    return ListTile(leading: Icon(icon, color: color), title: Text(title), subtitle: Text(time));
  }

  Widget _buildProfileOption(String title, IconData icon, VoidCallback onTap) {
    return ListTile(leading: Icon(icon), title: Text(title), trailing: const Icon(Icons.chevron_right), onTap: onTap);
  }
  // <- ADD THESE HELPER METHODS
Color _getRelevanceColor(double score) {
if (score >= 0.85) return Colors.green;
if (score >= 0.65) return Colors.blue;
if (score >= 0.45) return Colors.orange;
return Colors.grey;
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

}