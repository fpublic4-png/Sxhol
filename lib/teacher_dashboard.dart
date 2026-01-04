import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:myapp/lecture_response_page.dart';
import 'package:myapp/login_page.dart';
import 'package:myapp/teacher_profile_page.dart';
import 'package:myapp/teacher_notifications_popup.dart';
import 'package:myapp/manage_chapters_page.dart';
import 'package:myapp/upload_content_page.dart';
import 'package:myapp/manage_tests_page.dart';
import 'package:myapp/manage_pyqs_page.dart';
import 'package:myapp/send_homework_page.dart';
import 'package:myapp/manage_subjects_page.dart';
import 'package:myapp/manage_students_page.dart';
import 'package:myapp/take_attendance_page.dart';
import 'package:myapp/test_results_page.dart';
import 'package:myapp/manage_todo_list_page.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  String? _teacherName;
  bool _isClassTeacher = false;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _fetchTeacherData();
  }

  Future<void> _fetchTeacherData() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail');

    if (userEmail != null) {
      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (teacherQuery.docs.isNotEmpty) {
        final teacherData = teacherQuery.docs.first.data();
        if (mounted) {
          setState(() {
            _teacherName = teacherData['name'];
            _isClassTeacher = teacherData['isClassTeacher'] ?? false;
          });
        }
      }
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (Route<dynamic> route) => false,
      );
    }
  }

  void _onItemTapped(int index) {
    // This handles navigation from the drawer
    switch (index) {
      case 0: // Dashboard
        Navigator.pop(context);
        setState(() => _selectedIndex = 0);
        break;
      case 1: // Manage Chapters
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ManageChaptersPage()),
        );
        break;
      case 2: // Upload Content
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const UploadContentPage()),
        );
        break;
      case 3: // Manage Tests
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ManageTestsPage()),
        );
        break;
      case 4: // Manage PYQs
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ManagePyqsPage()),
        );
        break;
      case 5: // Send Homework
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SendHomeworkPage()),
        );
        break;
      case 6: // Manage Subjects (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ManageSubjectsPage()),
          );
        }
        break;
      case 7: // Manage Students (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ManageStudentsPage()),
          );
        }
        break;
      case 8: // Take Attendance (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const TakeAttendancePage()),
          );
        }
        break;
      case 9: // Tests Result (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const TestResultsPage()),
          );
        }
        break;
      case 10: // Lecture Response (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const LectureResponsePage(),
            ),
          );
        }
        break;
      case 11: // Manage To-Do List (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ManageTodoListPage()),
          );
        }
        break;
      default:
        Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Teacher Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () => showDialog(
              context: context,
              builder: (context) => const TeacherNotificationsPopup(),
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const TeacherProfilePage(),
              ),
            ),
            child: const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundImage: NetworkImage('https://picsum.photos/200'),
              ),
            ),
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: _buildDashboardBody(),
    );
  }

  Widget _buildDashboardBody() {
    // Display content based on whether the user is a class teacher
    if (_isClassTeacher) {
      // CLASS TEACHER DASHBOARD
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Class Teacher Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 16.0,
              crossAxisSpacing: 16.0,
              children: [
                _buildDashboardCard(
                  'Manage Students',
                  Icons.people,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ManageStudentsPage(),
                    ),
                  ),
                ),
                _buildDashboardCard(
                  'Manage Subjects',
                  Icons.subject,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ManageSubjectsPage(),
                    ),
                  ),
                ),
                _buildDashboardCard(
                  'Take Attendance',
                  Icons.event_available,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TakeAttendancePage(),
                    ),
                  ),
                ),
                _buildDashboardCard(
                  'Tests Result',
                  Icons.bar_chart,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TestResultsPage(),
                    ),
                  ),
                ),
                _buildDashboardCard(
                  'Lecture Response',
                  Icons.assignment_turned_in,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LectureResponsePage(),
                    ),
                  ),
                ),
                _buildDashboardCard(
                  'Manage To-Do List',
                  Icons.list_alt,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const ManageTodoListPage()),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    } else {
      // SUBJECT TEACHER DASHBOARD
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Subject Teacher Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 16.0,
              crossAxisSpacing: 16.0,
              children: [
                _buildDashboardCard(
                  'Manage Chapters',
                  Icons.library_books,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ManageChaptersPage(),
                    ),
                  ),
                ),
                _buildDashboardCard(
                  'Upload Content',
                  Icons.upload_file,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const UploadContentPage(),
                    ),
                  ),
                ),
                _buildDashboardCard(
                  'Manage Tests',
                  Icons.assignment,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ManageTestsPage(),
                    ),
                  ),
                ),
                _buildDashboardCard(
                  'Manage PYQs',
                  Icons.history_edu,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ManagePyqsPage(),
                    ),
                  ),
                ),
                _buildDashboardCard(
                  'Send Homework',
                  Icons.send,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SendHomeworkPage(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
  }

  Drawer _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Colors.green),
            child: Text(
              'Welcome, ${_teacherName ?? ''}',
              style: const TextStyle(color: Colors.white, fontSize: 24),
            ),
          ),
          _buildDrawerItem(Icons.dashboard, 'Dashboard', 0),
          _buildDrawerItem(Icons.library_books, 'Manage Chapters', 1),
          _buildDrawerItem(Icons.upload_file, 'Upload Content', 2),
          _buildDrawerItem(Icons.assignment, 'Manage Tests', 3),
          _buildDrawerItem(Icons.history_edu, 'Manage PYQs', 4),
          _buildDrawerItem(Icons.send, 'Send Homework', 5),
          if (_isClassTeacher)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Text(
                    'Class Teacher Actions',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
                _buildDrawerItem(Icons.subject, 'Manage Subjects', 6),
                _buildDrawerItem(Icons.people, 'Manage Students', 7),
                _buildDrawerItem(Icons.event_available, 'Take Attendance', 8),
                _buildDrawerItem(Icons.bar_chart, 'Tests Result', 9),
                _buildDrawerItem(
                  Icons.assignment_turned_in,
                  'Lecture Response',
                  10,
                ),
                _buildDrawerItem(Icons.list_alt, 'Manage To-Do List', 11),
              ],
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            onTap: _logout,
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardCard(String title, IconData icon, VoidCallback onTap) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50, color: Colors.green),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, int index) {
    final isSelected = _selectedIndex == index;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: isSelected ? Colors.green.withOpacity(0.2) : Colors.transparent,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: ListTile(
        leading: Icon(icon, color: isSelected ? Colors.green : Colors.black87),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.green : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: () => _onItemTapped(index),
      ),
    );
  }
}
