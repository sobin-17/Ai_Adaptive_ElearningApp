import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ai_learnhub/config.dart';
import 'package:ai_learnhub/models/course.dart';
import 'package:ai_learnhub/screens/instructor/course_content_screen.dart';

class InstructorDashboardScreen extends StatefulWidget {
  const InstructorDashboardScreen({Key? key}) : super(key: key);

  @override
  State<InstructorDashboardScreen> createState() => _InstructorDashboardScreenState();
}

class _InstructorDashboardScreenState extends State<InstructorDashboardScreen> {
  int _currentIndex = 0;
  bool _isLoading = true;
  
  // Data variables
  String instructorName = "";
  String initials = "";
  int totalStudents = 0;
  int totalCourses = 0;
  int totalQuizzes = 0;
  double avgScore = 0.0;
  List<dynamic> courses = [];
  List<dynamic> recentActivity = [];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      if (token == null) {
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/login');
        return;
      }

      // Fetch profile
      await _fetchProfile(token);
      
      // Fetch dashboard stats
      await _fetchStats(token);
      
      // Fetch courses
      await _fetchCourses(token);
      
      // Fetch recent activity
      await _fetchRecentActivity(token);
      
    } catch (e) {
      debugPrint("Dashboard load error: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error loading dashboard: $e")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchProfile(String token) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/auth/profile/"),
        headers: {"Authorization": "Token $token"},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          instructorName = data["name"] ?? "Instructor";
          initials = instructorName
              .split(" ")
              .map((e) => e.isNotEmpty ? e[0] : "")
              .take(2)
              .join()
              .toUpperCase();
        });
      } else if (response.statusCode == 401) {
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/login');
      }
    } catch (e) {
      debugPrint("Profile fetch error: $e");
    }
  }

  Future<void> _fetchStats(String token) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/instructor/stats/"),
        headers: {"Authorization": "Token $token"},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          totalStudents = data["total_students"] ?? 0;
          totalCourses = data["total_courses"] ?? 0;
          totalQuizzes = data["total_quizzes"] ?? 0;
          avgScore = (data["avg_score"] ?? 0.0).toDouble();
        });
      }
    } catch (e) {
      debugPrint("Stats fetch error: $e");
    }
  }

  Future<void> _fetchCourses(String token) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/instructor/courses/"),
        headers: {"Authorization": "Token $token"},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          courses = data["courses"] ?? [];
        });
      }
    } catch (e) {
      debugPrint("Courses fetch error: $e");
    }
  }

  Future<void> _fetchRecentActivity(String token) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/instructor/activity/"),
        headers: {"Authorization": "Token $token"},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          recentActivity = data["activities"] ?? [];
        });
      }
    } catch (e) {
      debugPrint("Activity fetch error: $e");
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Instructor Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.notifications), onPressed: () {}),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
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
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        child: Text(
                          initials.isEmpty ? "IN" : initials,
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              instructorName.isEmpty 
                                  ? 'Welcome, Instructor' 
                                  : 'Welcome, $instructorName',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Manage your courses and track student progress',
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
              const Text('Quick Stats', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      totalStudents.toString(),
                      'Students',
                      Colors.blue,
                      Icons.people,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      totalCourses.toString(),
                      'Courses',
                      Colors.green,
                      Icons.book,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      totalQuizzes.toString(),
                      'Quizzes',
                      Colors.orange,
                      Icons.quiz,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      '${avgScore.toStringAsFixed(0)}%',
                      'Avg Score',
                      Colors.purple,
                      Icons.analytics,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Your Courses', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () async {
                      final result = await Navigator.pushNamed(context, '/create-course');
                      if (result == true) {
                        _loadDashboardData();
                      }
                    },
                    child: const Text('Create New'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              courses.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Icons.book_outlined, size: 48, color: Colors.grey[400]),
                              const SizedBox(height: 8),
                              Text(
                                'No courses yet',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: courses.length,
                      itemBuilder: (context, index) {
                        final course = courses[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.primaries[index % Colors.primaries.length]
                                  .withOpacity(0.2),
                              child: Icon(
                                Icons.book,
                                color: Colors.primaries[index % Colors.primaries.length],
                              ),
                            ),
                            title: Text(course["title"] ?? "Course ${index + 1}"),
                            subtitle: Text(
                              '${course["student_count"] ?? 0} students enrolled',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              // Navigate to Course Content Management
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CourseContentScreen(
                                    course: Course(
                                      id: course["id"],
                                      title: course["title"] ?? "",
                                      description: course["description"] ?? "",
                                      instructorName: instructorName,
                                      studentCount: course["student_count"] ?? 0,
                                      createdAt: course["created_at"] ?? "",
                                    ),
                                  ),
                                ),
                              ).then((value) {
                                // Refresh when coming back
                                if (value == true) {
                                  _loadDashboardData();
                                }
                              });
                            },
                          ),
                        );
                      },
                    ),
              const SizedBox(height: 20),
              const Text('Recent Activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              recentActivity.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No recent activity',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ),
                      ),
                    )
                  : Column(
                      children: recentActivity.map((activity) {
                        return _buildActivityItem(
                          activity["title"] ?? "Activity",
                          activity["description"] ?? "",
                          activity["time_ago"] ?? "",
                          _getActivityIcon(activity["type"]),
                          _getActivityColor(activity["type"]),
                        );
                      }).toList(),
                    ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.pushNamed(context, '/create-course');
          if (result == true) {
            _loadDashboardData();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Create Course'),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.book), label: 'Courses'),
          BottomNavigationBarItem(icon: Icon(Icons.analytics), label: 'Analytics'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  IconData _getActivityIcon(String? type) {
    switch (type) {
      case 'submission':
        return Icons.assignment;
      case 'enrollment':
        return Icons.person_add;
      case 'question':
        return Icons.question_answer;
      default:
        return Icons.notifications;
    }
  }

  Color _getActivityColor(String? type) {
    switch (type) {
      case 'submission':
        return Colors.blue;
      case 'enrollment':
        return Colors.green;
      case 'question':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Widget _buildStatCard(String value, String label, Color color, IconData icon) {
    return Card(
      elevation: 2,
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
              label,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem(
    String title,
    String subtitle,
    String time,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.2),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: Text(
          time,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ),
    );
  }
}