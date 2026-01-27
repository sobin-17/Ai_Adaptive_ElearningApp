import 'package:ai_learnhub/screens/admin/admin_dashboard.dart';
import 'package:ai_learnhub/screens/admin/create_instructor.dart';
import 'package:ai_learnhub/screens/admin/manage_instructors.dart';
import 'package:ai_learnhub/screens/admin/manage_students.dart';
import 'package:ai_learnhub/screens/student/analytics_dashboard_screen.dart';
import 'package:ai_learnhub/screens/student/recommendations_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/theme_config.dart';
import 'navigation/app_router.dart';
import 'providers/auth_provider.dart';
import 'providers/course_provider.dart';
import 'providers/quiz_provider.dart';
import 'screens/student/settings_screen.dart';


void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CourseProvider()),
        ChangeNotifierProvider(create: (_) => QuizProvider()),
      ],
      child: MaterialApp(
        title: 'AI E-Learning',
        theme: ThemeConfig.lightTheme,
        darkTheme: ThemeConfig.darkTheme,
        initialRoute: '/',
        onGenerateRoute: AppRouter.generateRoute,
        debugShowCheckedModeBanner: false,
         routes: {
          '/analytics': (context) => const AnalyticsDashboardScreen(),
'/recommendations': (context) => const RecommendationsScreen(),
'/settings': (context) => const SettingsScreen(),
'/admin-dashboard': (_) => const AdminDashboard(),
'/admin-students': (_) => const ManageStudents(),
'/admin-create-instructor': (_) => const CreateInstructor(),
'/admin-instructors': (_) => const ManageInstructors(),

          
        
      },
      ),
    );
  }
}