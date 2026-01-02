import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:myapp/student_dashboard.dart';
import 'package:myapp/teacher_dashboard.dart';
import 'package:myapp/admin_dashboard.dart';
import 'package:myapp/login_page.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final userRole = prefs.getString('userRole');

    // Use a short delay to prevent flicker during initial load
    await Future.delayed(const Duration(milliseconds: 50));

    if (!mounted) return;

    if (userRole != null) {
      String initialRoute;
      switch (userRole) {
        case 'student':
          initialRoute = '/student_dashboard';
          break;
        case 'teacher':
          initialRoute = '/teacher_dashboard';
          break;
        case 'admin':
          initialRoute = '/admin_dashboard';
          break;
        default:
          initialRoute = '/login';
          break;
      }
      // Replace the current wrapper with the correct dashboard,
      // making the dashboard the new root of the navigation stack.
      Navigator.pushReplacementNamed(context, initialRoute);
    } else {
      // If no role is found, go to the main login page.
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show a loading indicator while we determine the auth state.
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.green)),
      ),
    );
  }
}
