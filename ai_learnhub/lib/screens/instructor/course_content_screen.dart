import 'package:flutter/material.dart';
import '../../models/course.dart';
import '../../models/module.dart';
import '../../services/instructor_service.dart';
import 'add_module_screen.dart';
import 'add_lesson_screen.dart';
import 'create_quiz_screen.dart';
import 'quiz_list_screen.dart';

class CourseContentScreen extends StatefulWidget {
  final Course course;

  const CourseContentScreen({Key? key, required this.course}) : super(key: key);

  @override
  State<CourseContentScreen> createState() => _CourseContentScreenState();
}

class _CourseContentScreenState extends State<CourseContentScreen> {
  List<Module> _modules = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadModules();
  }

  Future<void> _loadModules() async {
    setState(() => _isLoading = true);
    try {
      final modules = await InstructorService.getCourseModules(widget.course.id);
      setState(() {
        _modules = modules;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading modules: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.course.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.quiz),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => QuizListScreen(course: widget.course),
                ),
              ).then((_) {
                // Refresh if needed when returning from quiz list
                _loadModules();
              });
            },
            tooltip: 'View Quizzes',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadModules,
              child: _modules.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _modules.length,
                      itemBuilder: (context, index) {
                        return _buildModuleCard(_modules[index]);
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddModuleScreen(
                courseId: widget.course.id,
                moduleOrder: _modules.length,
              ),
            ),
          );
          if (result == true) _loadModules();
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Module'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_open, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No modules yet',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Add modules to organize your course content',
            style: TextStyle(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleCard(Module module) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: CircleAvatar(
          child: Text('${module.order + 1}'),
        ),
        title: Text(
          module.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${module.lessonCount} lessons'),
        children: [
          if (module.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(module.description),
            ),
          ...module.lessons.map((lesson) => ListTile(
                leading: Icon(
                  lesson.videoUrl != null ? Icons.play_circle : Icons.article,
                  color: Colors.blue,
                ),
                title: Text(lesson.title),
                subtitle: Text('${lesson.durationMinutes} min'),
                trailing: const Icon(Icons.chevron_right),
              )),
          Padding(
            padding: const EdgeInsets.all(8),
            child: ElevatedButton.icon(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddLessonScreen(
                      moduleId: module.id,
                      moduleName: module.title,
                      lessonOrder: module.lessons.length,
                    ),
                  ),
                );
                if (result == true) _loadModules();
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Lesson'),
            ),
          ),
        ],
      ),
    );
  }
}