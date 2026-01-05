import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:myapp/admin_dashboard.dart';
import 'package:myapp/admin_login_page.dart';
import 'package:myapp/ai_doubt_screen.dart';
import 'package:myapp/auth_wrapper.dart';
import 'package:myapp/firebase_options.dart';
import 'package:myapp/login_page.dart';
import 'package:myapp/manage_admins_page.dart';
import 'package:myapp/manage_students_page.dart';
import 'package:myapp/manage_teachers_page.dart';
import 'package:myapp/notify_students_page.dart';
import 'package:myapp/notify_teachers_page.dart';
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

// 1. Converted to a StatefulWidget to manage the back-button logic.
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // 2. A navigator key to access the navigator's state.
  final _navigatorKey = GlobalKey<NavigatorState>();
  DateTime? _lastPressed;

  @override
  Widget build(BuildContext context) {
    // 3. The WillPopScope is now at the root of the app.
    return MaterialApp(
      // 4. The navigatorKey is assigned to the MaterialApp.
      navigatorKey: _navigatorKey,
      title: 'SaiLearn',
      theme: ThemeData(
        primarySwatch: Colors.green,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: WillPopScope(
        onWillPop: () async {
          // First, check if the current navigator can be popped.
          final didPop = await _navigatorKey.currentState?.maybePop() ?? false;

          // If it can be popped (i.e., we're not on the main screen),
          // then the back button will work as normal.
          if (didPop) {
            return false;
          }

          // If we can't pop, we're on the main screen.
          // Now, we implement the "press again to exit" logic.
          final now = DateTime.now();
          if (_lastPressed == null ||
              now.difference(_lastPressed!) > const Duration(seconds: 2)) {
            _lastPressed = now;
            ScaffoldMessenger.of(_navigatorKey.currentContext!).showSnackBar(
              const SnackBar(
                content: Text('Press back again to exit'),
                duration: Duration(seconds: 2),
              ),
            );
            return false; // Don't exit the app yet.
          }
          return true; // Exit the app.
        },
        child: const AuthWrapper(),
      ),
      routes: {
        '/login': (context) => const LoginPage(),
        '/student_login': (context) => const StudentLoginPage(),
        '/student_dashboard': (context) => const StudentDashboard(),
        '/teacher_login': (context) => const TeacherLoginPage(),
        '/admin_login': (context) => const AdminLoginPage(),
        '/teacher_dashboard': (context) => const TeacherDashboard(),
        '/admin_dashboard': (context) => const AdminDashboard(),
        '/ai_doubt_screen': (context) => const AiDoubtScreen(),
        '/manage_students': (context) => const ManageStudentsPage(),
        '/manage_teachers': (context) => const ManageTeachersPage(),
        '/manage_admins': (context) => const ManageAdminsPage(),
        '/notify_students': (context) => const NotifyStudentsPage(),
        '/notify_teachers': (context) => const NotifyTeachersPage(),
      },
      debugShowCheckedModeBanner: false,
    );
  }
}
