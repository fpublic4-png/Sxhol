import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:myapp/lecture_response_page.dart';
import 'package:myapp/school_selection_page.dart';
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
import 'package:myapp/teacher_notify_students_page.dart';
import 'dart:developer' as developer;

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  String? _teacherName;
  String? _schoolName;
  String? _teacherId;
  bool _isClassTeacher = false;
  int _selectedIndex = 0;
  String? _schoolId;
  bool _hasUnreadNotifications = false;

  @override
  void initState() {
    super.initState();
    _fetchTeacherData();
  }

  Future<void> _fetchTeacherData() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail');
    final schoolId = prefs.getString('selectedSchoolId');
    final schoolName = prefs.getString('selectedSchoolName');
    setState(() {
      _schoolId = schoolId;
      _schoolName = schoolName;
    });

    if (userEmail != null && schoolId != null) {
      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('email', isEqualTo: userEmail)
          .where('schoolId', isEqualTo: schoolId)
          .limit(1)
          .get();

      if (teacherQuery.docs.isNotEmpty) {
        final teacherDoc = teacherQuery.docs.first;
        final teacherData = teacherDoc.data();
        final teacherId = teacherData['teacherId'] as String?;
        if (teacherId != null) {
          await prefs.setString('teacherId', teacherId);
        }

        if (mounted) {
          setState(() {
            _teacherId = teacherId;
            _teacherName = teacherData['name'];
            _isClassTeacher = teacherData['isClassTeacher'] ?? false;
          });
          _checkUnreadNotifications();
        }
      }
    }
  }

  Future<void> _checkUnreadNotifications() async {
    if (_schoolId == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastReadTimestamp = prefs.getString('lastReadTeacherNotificationTimestamp');

      Query query = FirebaseFirestore.instance
          .collection('notifications')
          .where('schoolId', isEqualTo: _schoolId)
          .where('recipient', isEqualTo: 'teachers');

      if (lastReadTimestamp != null) {
        query = query.where('timestamp', isGreaterThan: Timestamp.fromMillisecondsSinceEpoch(int.parse(lastReadTimestamp)));
      }

      final snapshot = await query.get();

      if (mounted) {
        setState(() {
          _hasUnreadNotifications = snapshot.docs.isNotEmpty;
        });
      }
    } catch (e) {
      developer.log('Error checking unread notifications: $e');
    }
  }


  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear(); // Clears all data
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const SchoolSelectionPage()),
        (Route<dynamic> route) => false,
      );
    }
  }

  void _onItemTapped(int index) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context); // Close the drawer if open
    }
    switch (index) {
      case 0: // Dashboard
        setState(() => _selectedIndex = 0);
        break;
      case 1: // Manage Chapters
        Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageChaptersPage()));
        break;
      case 2: // Upload Content
        Navigator.push(context, MaterialPageRoute(builder: (context) => const UploadContentPage()));
        break;
      case 3: // Manage Tests
        Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageTestsPage()));
        break;
      case 4: // Manage PYQs
        Navigator.push(context, MaterialPageRoute(builder: (context) => const ManagePyqsPage()));
        break;
      case 5: // Send Homework
        Navigator.push(context, MaterialPageRoute(builder: (context) => const SendHomeworkPage()));
        break;
      case 6: // Notify Students (New)
        Navigator.push(context, MaterialPageRoute(builder: (context) => const TeacherNotifyStudentsPage()));
        break;
      case 7: // Manage Subjects (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageSubjectsPage()));
        }
        break;
      case 8: // Manage Students (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageStudentsPage()));
        }
        break;
      case 9: // Take Attendance (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const TakeAttendancePage()));
        }
        break;
      case 10: // Tests Result (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const TestResultsPage()));
        }
        break;
      case 11: // Lecture Response (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const LectureResponsePage()));
        }
        break;
      case 12: // Manage To-Do List (Class Teacher)
        if (_isClassTeacher) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageTodoListPage()));
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_schoolName ?? 'Teacher Dashboard'),
        actions: [
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.notifications),
                if (_hasUnreadNotifications)
                  Positioned(
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(1),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 12,
                        minHeight: 12,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () => showDialog(
              context: context, 
              builder: (context) => TeacherNotificationsPopup(schoolId: _schoolId!)
            ).then((_) async {
                 final prefs = await SharedPreferences.getInstance();
                 await prefs.setString('lastReadTeacherNotificationTimestamp', DateTime.now().millisecondsSinceEpoch.toString());
                _checkUnreadNotifications();
            }),
          ),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const TeacherProfilePage())),
            child: const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircleAvatar(backgroundImage: NetworkImage('https://picsum.photos/200')),
            ),
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: _buildDashboardBody(),
    );
  }

  Widget _buildDashboardBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Teacher Actions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 16.0,
            crossAxisSpacing: 16.0,
            children: [
              _buildDashboardCard('Manage Chapters', Icons.library_books, () => _onItemTapped(1)),
              _buildDashboardCard('Upload Content', Icons.upload_file, () => _onItemTapped(2)),
              _buildDashboardCard('Manage Tests', Icons.assignment, () => _onItemTapped(3)),
              _buildDashboardCard('Manage PYQs', Icons.history_edu, () => _onItemTapped(4)),
              _buildDashboardCard('Send Homework', Icons.send, () => _onItemTapped(5)),
              _buildDashboardCard('Notify Students', Icons.campaign, () => _onItemTapped(6)),
            ],
          ),
          if (_isClassTeacher) ...[
            const SizedBox(height: 24),
            const Text(
              'Class Teacher Actions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 16.0,
              crossAxisSpacing: 16.0,
              children: [
                _buildDashboardCard('Manage Students', Icons.people, () => _onItemTapped(8)),
                _buildDashboardCard('Manage Subjects', Icons.subject, () => _onItemTapped(7)),
                _buildDashboardCard('Take Attendance', Icons.event_available, () => _onItemTapped(9)),
                _buildDashboardCard('Tests Result', Icons.bar_chart, () => _onItemTapped(10)),
                _buildDashboardCard('Lecture Response', Icons.assignment_turned_in, () => _onItemTapped(11)),
                _buildDashboardCard('Manage To-Do List', Icons.list_alt, () => _onItemTapped(12)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Drawer _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Colors.green),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _schoolName ?? 'School Name',
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Welcome, ${_teacherName ?? ''}',
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
          ),
          _buildDrawerItem(Icons.dashboard, 'Dashboard', 0),
          const Divider(),
          _buildDrawerItem(Icons.library_books, 'Manage Chapters', 1),
          _buildDrawerItem(Icons.upload_file, 'Upload Content', 2),
          _buildDrawerItem(Icons.assignment, 'Manage Tests', 3),
          _buildDrawerItem(Icons.history_edu, 'Manage PYQs', 4),
          _buildDrawerItem(Icons.send, 'Send Homework', 5),
          _buildDrawerItem(Icons.campaign, 'Notify Students', 6),
          if (_isClassTeacher) ...[
            const Divider(),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text('Class Teacher Actions', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
            ),
            _buildDrawerItem(Icons.subject, 'Manage Subjects', 7),
            _buildDrawerItem(Icons.people, 'Manage Students', 8),
            _buildDrawerItem(Icons.event_available, 'Take Attendance', 9),
            _buildDrawerItem(Icons.bar_chart, 'Tests Result', 10),
            _buildDrawerItem(Icons.assignment_turned_in, 'Lecture Response', 11),
            _buildDrawerItem(Icons.list_alt, 'Manage To-Do List', 12),
          ],
          const Divider(),
          ListTile(leading: const Icon(Icons.logout), title: const Text('Logout'), onTap: _logout),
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
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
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
        title: Text(title, style: TextStyle(color: isSelected ? Colors.green : Colors.black87, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
        onTap: () => _onItemTapped(index),
        selected: isSelected,
      ),
    );
  }
}