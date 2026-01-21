import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Import for SystemNavigator
import 'package:firebase_core/firebase_core.dart';
import 'package:myapp/admin_dashboard.dart';
import 'package:myapp/admin_login_page.dart';
import 'package:myapp/admin_manage_students_page.dart';
import 'package:myapp/ai_doubt_screen.dart';
import 'package:myapp/firebase_options.dart';
import 'package:myapp/login_page.dart';
import 'package:myapp/manage_admins_page.dart';
import 'package:myapp/manage_schools_page.dart';
import 'package:myapp/manage_students_page.dart';
import 'package:myapp/manage_teachers_page.dart';
import 'package:myapp/notify_students_page.dart';
import 'package:myapp/notify_teachers_page.dart';
import 'package:myapp/school_selection_page.dart';
import 'package:myapp/splash_screen.dart';
import 'package:myapp/student_dashboard.dart';
import 'package:myapp/student_login_page.dart';
import 'package:myapp/teacher_dashboard.dart';
import 'package:myapp/teacher_login_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: MyFirebaseConfig.config["apiKey"]!,
      authDomain: MyFirebaseConfig.config["authDomain"]!,
      projectId: MyFirebaseConfig.config["projectId"]!,
      storageBucket: MyFirebaseConfig.config["storageBucket"]!,
      messagingSenderId: MyFirebaseConfig.config["messagingSenderId"]!,
      appId: MyFirebaseConfig.config["appId"]!,
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  DateTime? _lastPressed;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'SaiLearn',
      theme: ThemeData(
        primarySwatch: Colors.green,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      initialRoute: '/',
      routes: {
        '/': (p0) => PopScope(
          canPop: false,
          onPopInvoked: (didPop) {
            if (didPop) {
              return;
            }

            final navigator = _navigatorKey.currentState;
            if (navigator == null) {
              return;
            }

            String? currentRouteName;
            navigator.popUntil((route) {
              currentRouteName = route.settings.name;
              return true;
            });

            final isDashboard = [
              '/student_dashboard',
              '/teacher_dashboard',
              '/admin_dashboard'
            ].contains(currentRouteName);

            if (isDashboard || !navigator.canPop()) {
              final now = DateTime.now();
              if (_lastPressed == null ||
                  now.difference(_lastPressed!) > const Duration(seconds: 2)) {
                _lastPressed = now;
                ScaffoldMessenger.of(navigator.context).showSnackBar(
                  const SnackBar(
                    content: Text('Press back again to exit'),
                    duration: Duration(seconds: 2),
                  ),
                );
              } else {
                SystemNavigator.pop();
              }
            } else {
              navigator.pop();
            }
          },
          child: const SplashScreen(),
        ),
        '/school_selection': (context) => const SchoolSelectionPage(),
        '/login': (context) => const LoginPage(),
        '/student_login': (context) => const StudentLoginPage(),
        '/student_dashboard': (context) => const StudentDashboard(),
        '/teacher_login': (context) => const TeacherLoginPage(),
        '/admin_login': (context) => const AdminLoginPage(),
        '/teacher_dashboard': (context) => const TeacherDashboard(),
        '/admin_dashboard': (context) => const AdminDashboard(),
        '/ai_doubt_screen': (context) => const AiDoubtScreen(),
        '/manage_students': (context) => const ManageStudentsPage(),
        '/admin_manage_students': (context) => const AdminManageStudentsPage(),
        '/manage_teachers': (context) => const ManageTeachersPage(),
        '/manage_admins': (context) => const ManageAdminsPage(),
        '/notify_students': (context) => const NotifyStudentsPage(),
        '/notify_teachers': (context) => const NotifyTeachersPage(),
        '/manage_schools': (context) => const ManageSchoolsPage(),
      },
      debugShowCheckedModeBanner: false,
    );
  }
}
