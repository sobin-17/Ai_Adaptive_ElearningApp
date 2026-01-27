import 'package:ai_learnhub/models/module.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../config.dart';
import '../../models/course.dart';
import '../../services/course_service.dart';
import 'lesson_viewer_screen.dart';
import 'student_quiz_list_screen.dart';

class CourseDetailScreen extends StatefulWidget {
  final int courseId;

  const CourseDetailScreen({Key? key, required this.courseId}) : super(key: key);

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  CourseDetail? _courseDetail;
  bool _isLoading = true;
  List<dynamic> _quizzes = [];
  Map<int, bool> _completedQuizzes = {}; // quizId -> passed
  Map<int, bool> _completedLessons = {}; // lessonId -> completed
  double _overallProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _loadCourseDetail();
  }

  Future<void> _loadCourseDetail() async {
    setState(() => _isLoading = true);
    
    try {
      // Load course details first
      final detail = await CourseService.getCourseDetail(widget.courseId);
      
      setState(() {
        _courseDetail = detail;
      });
      
      // Then load quizzes and progress (needs course detail to be loaded first)
      await _loadQuizzesAndProgress();
      
      setState(() {
        _calculateProgress();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading course: $e')),
        );
      }
    }
  }

  Future<void> _loadQuizzesAndProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");
      if (token == null) return;

      // Load quizzes
      final quizResponse = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/instructor/courses/${widget.courseId}/quizzes/"),
        headers: {"Authorization": "Token $token"},
      );

      // Load quiz history
      final historyResponse = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/student/quiz-history/"),
        headers: {"Authorization": "Token $token"},
      );

      if (quizResponse.statusCode == 200) {
        final quizData = jsonDecode(quizResponse.body);
        _quizzes = quizData['quizzes'] ?? [];
      }

      // Process completed quizzes
      if (historyResponse.statusCode == 200) {
        final history = jsonDecode(historyResponse.body);
        for (var submission in history['submissions'] ?? []) {
          final quizId = submission['quiz_id'];
          final passed = submission['passed'] == true;
          if (quizId != null) {
            _completedQuizzes[quizId is int ? quizId : int.parse(quizId.toString())] = passed;
          }
        }
      }

      // Load lesson progress for this course
      if (_courseDetail != null) {
        for (var module in _courseDetail!.modules) {
          for (var lesson in module.lessons) {
            try {
              final progressResponse = await http.get(
                Uri.parse("${ApiConfig.baseUrl}/api/student/lessons/${lesson.id}/progress/"),
                headers: {"Authorization": "Token $token"},
              );

              if (progressResponse.statusCode == 200) {
                final progressData = jsonDecode(progressResponse.body);
                final completed = progressData['completed'] ?? false;
                _completedLessons[lesson.id] = completed;
              }
            } catch (e) {
              debugPrint('Error loading lesson ${lesson.id} progress: $e');
            }
          }
        }
      }
      
    } catch (e) {
      debugPrint('Error loading quizzes: $e');
    }
  }

  void _calculateProgress() {
    if (_courseDetail == null) return;

    int totalItems = 0;
    int completedItems = 0;

    // Count lessons
    for (var module in _courseDetail!.modules) {
      totalItems += module.lessons.length;
      for (var lesson in module.lessons) {
        if (_completedLessons[lesson.id] == true) {
          completedItems++;
        }
      }
    }

    // Count quizzes
    totalItems += _quizzes.length;
    completedItems += _completedQuizzes.values.where((passed) => passed).length;

    _overallProgress = totalItems > 0 ? completedItems / totalItems : 0.0;
  }

  bool _isModuleUnlocked(int moduleIndex) {
    // First module is always unlocked
    if (moduleIndex == 0) return true;
    if (_courseDetail == null) return false;

    // Check if previous module is completed
    if (moduleIndex > 0 && moduleIndex < _courseDetail!.modules.length) {
      final previousModule = _courseDetail!.modules[moduleIndex - 1];
      return _isModuleCompleted(previousModule);
    }

    return false;
  }

  bool _isModuleCompleted(Module module) {
    // All lessons must be completed
    for (var lesson in module.lessons) {
      if (_completedLessons[lesson.id] != true) {
        return false;
      }
    }

    // Check if there's a quiz for this module
    final moduleQuiz = _quizzes.firstWhere(
      (quiz) => quiz['module_id'] == module.id,
      orElse: () => null,
    );

    if (moduleQuiz != null) {
      final quizId = moduleQuiz['id'];
      return _completedQuizzes[quizId] == true;
    }

    return module.lessons.isNotEmpty; // Module completed if all lessons done
  }

  bool _isLessonUnlocked(int moduleIndex, int lessonIndex) {
    if (_courseDetail == null) return false;

    // First lesson of unlocked module is always available
    if (lessonIndex == 0) {
      return _isModuleUnlocked(moduleIndex);
    }

    // Previous lesson must be completed
    final module = _courseDetail!.modules[moduleIndex];
    if (lessonIndex > 0 && lessonIndex < module.lessons.length) {
      final previousLesson = module.lessons[lessonIndex - 1];
      return _completedLessons[previousLesson.id] == true;
    }

    return false;
  }

  Future<void> _markLessonComplete(int lessonId) async {
    // Optimistically update UI
    setState(() {
      _completedLessons[lessonId] = true;
      _calculateProgress();
    });

    // Save to backend
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");
      if (token == null) return;

      final response = await http.post(
        Uri.parse("${ApiConfig.baseUrl}/api/student/lessons/$lessonId/progress/"),
        headers: {
          "Authorization": "Token $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          'completed': true,
          'time_spent_minutes': 1, // You can track actual time
        }),
      );

      if (response.statusCode != 200) {
        debugPrint('Failed to save lesson progress: ${response.statusCode}');
        // Optionally revert the UI change if save failed
      } else {
        debugPrint('Lesson $lessonId marked as complete');
        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Lesson completed! ✓'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error marking lesson complete: $e');
      // Optionally revert the UI change
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving progress: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_courseDetail == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Course')),
        body: const Center(child: Text('Course not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_courseDetail!.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.quiz),
            tooltip: 'View Quizzes',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StudentQuizListScreen(
                    courseId: widget.courseId,
                    courseTitle: _courseDetail!.title,
                  ),
                ),
              ).then((_) => _loadCourseDetail());
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadCourseDetail,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Course header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _courseDetail!.title,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _courseDetail!.description,
                      style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.person, size: 20, color: Colors.grey[700]),
                        const SizedBox(width: 8),
                        Text(_courseDetail!.instructorName),
                        const SizedBox(width: 24),
                        Icon(Icons.folder, size: 20, color: Colors.grey[700]),
                        const SizedBox(width: 8),
                        Text('${_courseDetail!.totalModules} modules'),
                        const SizedBox(width: 24),
                        Icon(Icons.play_lesson, size: 20, color: Colors.grey[700]),
                        const SizedBox(width: 8),
                        Text('${_courseDetail!.totalLessons} lessons'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Progress Bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Overall Progress',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[700],
                          ),
                        ),
                        Text(
                          '${(_overallProgress * 100).toInt()}%',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: _overallProgress,
                      minHeight: 8,
                      backgroundColor: Colors.grey[300],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Modules and lessons
              if (_courseDetail!.modules.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text('No content available yet'),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _courseDetail!.modules.length,
                  itemBuilder: (context, index) {
                    return _buildModuleCard(_courseDetail!.modules[index], index);
                  },
                ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModuleCard(Module module, int moduleIndex) {
    final isUnlocked = _isModuleUnlocked(moduleIndex);
    final isCompleted = _isModuleCompleted(module);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: CircleAvatar(
            backgroundColor: isCompleted
                ? Colors.green.withOpacity(0.2)
                : isUnlocked
                    ? Colors.blue.withOpacity(0.2)
                    : Colors.grey.withOpacity(0.2),
            child: Icon(
              isCompleted
                  ? Icons.check_circle
                  : isUnlocked
                      ? Icons.lock_open
                      : Icons.lock,
              color: isCompleted
                  ? Colors.green
                  : isUnlocked
                      ? Colors.blue
                      : Colors.grey,
            ),
          ),
          title: Text(
            module.title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: isUnlocked ? Colors.black : Colors.grey,
            ),
          ),
          subtitle: Text(
            '${module.lessonCount} lessons',
            style: TextStyle(
              color: isUnlocked ? Colors.grey[600] : Colors.grey[400],
            ),
          ),
          children: [
            if (module.description.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text(
                  module.description,
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
            ...module.lessons.asMap().entries.map((entry) {
              final lessonIndex = entry.key;
              final lesson = entry.value;
              final lessonUnlocked = _isLessonUnlocked(moduleIndex, lessonIndex);
              final lessonCompleted = _completedLessons[lesson.id] == true;

              return ListTile(
                enabled: lessonUnlocked,
                leading: Icon(
                  lessonCompleted
                      ? Icons.check_circle
                      : lessonUnlocked
                          ? (lesson.videoUrl != null && lesson.videoUrl!.isNotEmpty
                              ? Icons.play_circle_outline
                              : Icons.article_outlined)
                          : Icons.lock,
                  color: lessonCompleted
                      ? Colors.green
                      : lessonUnlocked
                          ? Colors.blue
                          : Colors.grey,
                ),
                title: Text(
                  lesson.title,
                  style: TextStyle(
                    color: lessonUnlocked ? Colors.black : Colors.grey,
                  ),
                ),
                subtitle: Text(
                  '${lesson.durationMinutes} min',
                  style: TextStyle(
                    color: lessonUnlocked ? Colors.grey[600] : Colors.grey[400],
                  ),
                ),
                trailing: lessonUnlocked ? const Icon(Icons.chevron_right) : null,
                onTap: lessonUnlocked
                    ? () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LessonViewerScreen(
                              lesson: lesson,
                              moduleTitle: module.title,
                              
                            ),
                          ),
                        );
                        // Mark as complete after viewing
                        if (!lessonCompleted) {
                          _markLessonComplete(lesson.id);
                        }
                      }
                    : () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Complete previous lessons first'),
                          ),
                        );
                      },
              );
            }).toList(),

            // Module Quiz (if exists)
            ..._quizzes.where((quiz) => quiz['module_id'] == module.id).map((quiz) {
              final quizId = quiz['id'];
              final quizPassed = _completedQuizzes[quizId] == true;
              final allLessonsCompleted = module.lessons.every(
                (lesson) => _completedLessons[lesson.id] == true,
              );

              return Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                decoration: BoxDecoration(
                  color: quizPassed
                      ? Colors.green.withOpacity(0.1)
                      : allLessonsCompleted
                          ? Colors.orange.withOpacity(0.1)
                          : Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: quizPassed
                        ? Colors.green
                        : allLessonsCompleted
                            ? Colors.orange
                            : Colors.grey,
                    width: 2,
                  ),
                ),
                child: ListTile(
                  enabled: allLessonsCompleted && !quizPassed, // Disable if already passed
                  leading: Icon(
                    quizPassed
                        ? Icons.verified
                        : allLessonsCompleted
                            ? Icons.quiz
                            : Icons.lock,
                    color: quizPassed
                        ? Colors.green
                        : allLessonsCompleted
                            ? Colors.orange
                            : Colors.grey,
                    size: 32,
                  ),
                  title: Text(
                    quiz['title'] ?? 'Module Quiz',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: quizPassed 
                          ? Colors.green
                          : allLessonsCompleted 
                              ? Colors.orange 
                              : Colors.grey,
                    ),
                  ),
                  subtitle: Text(
                    quizPassed
                        ? '✓ Passed - Next module unlocked!'
                        : allLessonsCompleted
                            ? '⚠️ Required to unlock next module'
                            : '🔒 Complete all lessons first',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: quizPassed
                          ? Colors.green
                          : allLessonsCompleted
                              ? Colors.orange[700]
                              : Colors.grey,
                    ),
                  ),
                  trailing: quizPassed 
                      ? const Icon(Icons.check_circle, color: Colors.green, size: 32)
                      : allLessonsCompleted
                          ? const Icon(Icons.arrow_forward, color: Colors.orange)
                          : null,
                  onTap: allLessonsCompleted && !quizPassed
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StudentQuizListScreen(
                                courseId: widget.courseId,
                                courseTitle: _courseDetail!.title,
                              ),
                            ),
                          ).then((_) => _loadCourseDetail());
                        }
                      : quizPassed
                          ? () {
                              // Show already passed message
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('You have already passed this quiz! ✓'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          : null,
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}