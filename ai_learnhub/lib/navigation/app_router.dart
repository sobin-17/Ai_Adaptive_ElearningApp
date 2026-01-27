import 'package:flutter/material.dart';
import '../screens/onboarding/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/student/student_dashboard_screen.dart';
import '../screens/student/my_courses_screen.dart';
import '../screens/student/course_detail_screen.dart';
import '../screens/student/lesson_viewer_screen.dart';
import '../screens/student/adaptive_quiz_screen.dart';
import '../screens/student/doubt_solver_screen.dart';
import '../screens/student/my_groups_screen.dart';
import '../screens/instructor/instructor_dashboard_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/instructor/create_course_screen.dart';
class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/':
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case '/onboarding':
        return MaterialPageRoute(builder: (_) => const OnboardingScreen());
      case '/login':
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case '/register':
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case '/forgot-password':
        return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());  
      case '/student-dashboard':
        return MaterialPageRoute(builder: (_) => const StudentDashboardScreen());
      case '/my-courses':
        return MaterialPageRoute(builder: (_) => const MyCoursesScreen());
      case '/course-detail':
  final courseId = settings.arguments as int;

  return MaterialPageRoute(
    builder: (_) => CourseDetailScreen(courseId: courseId),
  );

     case '/lesson-view':
  final args = settings.arguments as Map<String, dynamic>;

  return MaterialPageRoute(
    builder: (_) => LessonViewerScreen(
      lesson: args['lesson'],
      moduleTitle: args['moduleTitle'],
    ),
  );

      case '/adaptive-quiz':
        return MaterialPageRoute(builder: (_) => const AdaptiveQuizScreen());
      case '/doubt-solver':
        return MaterialPageRoute(builder: (_) => const DoubtSolverScreen());
      case '/my-groups':
        return MaterialPageRoute(builder: (_) => const MyGroupsScreen());
      case '/instructor-dashboard':
        return MaterialPageRoute(builder: (_) => const InstructorDashboardScreen());
      case '/create-course': // ✅ ADD THIS
        return MaterialPageRoute(builder: (_) => const CreateCourseScreen());
       
  
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(child: Text('No route defined for ${settings.name}')),
          ),
        );
    }
  }
}