import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;

class TeacherLoginPage extends StatefulWidget {
  const TeacherLoginPage({super.key});

  @override
  State<TeacherLoginPage> createState() => _TeacherLoginPageState();
}

class _TeacherLoginPageState extends State<TeacherLoginPage> {
  final _teacherIdController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('userRole') == 'teacher') {
      final userId = prefs.getString('userId');
      if (userId != null) {
        setState(() {
          _teacherIdController.text = userId;
        });
      }
    }
  }

  Future<void> _login() async {
    if (_teacherIdController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      _showErrorDialog('Please enter both Teacher ID and password.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final schoolId = prefs.getString('selectedSchoolId');

      if (schoolId == null) {
        _showErrorDialog('No school selected. Please restart the app and select a school.');
        setState(() => _isLoading = false);
        return;
      }

      final teacherId = _teacherIdController.text.trim();
      final password = _passwordController.text;

      // 1. Fetch teacher data from Firestore to get the email
      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('schoolId', isEqualTo: schoolId)
          .where('teacherId', isEqualTo: teacherId)
          .limit(1)
          .get();

      if (teacherQuery.docs.isEmpty) {
        _showErrorDialog('Invalid Teacher ID or password for this school.');
        setState(() => _isLoading = false);
        return;
      }

      final teacherData = teacherQuery.docs.first.data();
      final email = teacherData['email'] as String?;

      if (email == null || email.isEmpty) {
        _showErrorDialog('Could not find a valid email for this teacher. Please contact administration.');
        setState(() => _isLoading = false);
        return;
      }

      // 2. Sign in with Firebase Auth using the fetched email
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user != null) {
        // On successful authentication, save session and navigate
        await prefs.setString('userRole', 'teacher');
        await prefs.setString('userId', teacherId);
        await prefs.setString('userEmail', email);

        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/teacher_dashboard',
          (Route<dynamic> route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      developer.log(
        'Firebase Auth login failed',
        name: 'myapp.teacher_login',
        error: e,
      );
      String message = 'Invalid Teacher ID or password.';
      if (e.code == 'invalid-email') {
         message = 'The Teacher ID is linked to an invalid email format.';
      }
      _showErrorDialog(message);
    } catch (e, s) {
      developer.log(
        'An unexpected error occurred during login.',
        name: 'myapp.teacher_login',
        error: e,
        stackTrace: s,
      );
      _showErrorDialog('An unexpected error occurred. Please try again later.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showErrorDialog(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Login Failed'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.green),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Container(
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  spreadRadius: 5,
                  blurRadius: 7,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Teacher Login',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter your Teacher ID and password to continue',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _teacherIdController,
                  decoration: InputDecoration(
                    labelText: 'Teacher ID',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                  ),
                  enabled: !_isLoading,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: !_isPasswordVisible,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          _isPasswordVisible = !_isPasswordVisible;
                        });
                      },
                    ),
                  ),
                  enabled: !_isLoading,
                ),
                const SizedBox(height: 32),
                if (_isLoading)
                  const CircularProgressIndicator()
                else
                  ElevatedButton.icon(
                    onPressed: _login,
                    icon: const Icon(Icons.arrow_forward, color: Colors.white),
                    label: const Text('Sign In', style: TextStyle(fontSize: 18)),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.green,
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
