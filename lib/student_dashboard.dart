import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'dart:developer' as developer;
import 'student_profile_page.dart';
import 'notifications_popup.dart';
import 'tests_page.dart';
import 'ai_doubt_screen.dart';
import 'student_pyqs_page.dart';
import 'study_material_page.dart'; // Import the new Study Material page

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedIndex = 0;
  String? _studentName;
  bool _hasUnreadNotifications = false;
  bool _hasUnreadTests = false;

  @override
  void initState() {
    super.initState();
    _fetchStudentName();
    _checkUnreadNotifications();
    _checkUnreadTests();
  }

  Future<void> _fetchStudentName() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      if (userId == null) {
        developer.log(
          'User ID not found in SharedPreferences',
          name: 'myapp.student_dashboard',
        );
        return;
      }

      final studentDoc = await FirebaseFirestore.instance
          .collection('students')
          .doc(userId)
          .get();
      if (studentDoc.exists) {
        setState(() {
          _studentName = studentDoc.data()?['name'] ?? 'Student';
        });
      } else {
        final studentQuery = await FirebaseFirestore.instance
            .collection('students')
            .where('studentId', isEqualTo: userId)
            .get();
        if (studentQuery.docs.isNotEmpty) {
          setState(() {
            _studentName = studentQuery.docs.first.data()['name'] ?? 'Student';
          });
        }
      }
    } catch (e, s) {
      developer.log(
        'Error fetching student name',
        name: 'myapp.student_dashboard',
        error: e,
        stackTrace: s,
      );
    }
  }

  Future<void> _checkUnreadNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      if (userId == null) return;

      final notificationsSnapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .limit(1)
          .get();

      if (mounted) {
        setState(() {
          _hasUnreadNotifications = notificationsSnapshot.docs.isNotEmpty;
        });
      }
    } catch (e) {
      developer.log('Error checking unread notifications: $e');
    }
  }

  Future<void> _checkUnreadTests() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      if (userId == null) return;

      final testsSnapshot = await FirebaseFirestore.instance
          .collection('tests')
          .where('isRead', isEqualTo: false)
          .limit(1)
          .get();

      if (mounted) {
        setState(() {
          _hasUnreadTests = testsSnapshot.docs.isNotEmpty;
        });
      }
    } catch (e) {
      developer.log('Error checking unread tests: $e');
    }
  }

  void _onItemTapped(int index) {
    if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const AiDoubtScreen()),
      );
    } else {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  void _showNotificationsPopup() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          contentPadding: EdgeInsets.zero,
          content: const NotificationsPopup(),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        );
      },
    ).then((_) => _checkUnreadNotifications());
  }

  Widget _buildNavItem(IconData icon, String label, int index, {bool hasNotification = false}) {
    final isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeIn,
            transform: isSelected
                ? (Matrix4.identity()..scale(1.2))
                : Matrix4.identity(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: isSelected ? Colors.green : Colors.grey,
                  size: 24,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.green : Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (hasNotification)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(
                  minWidth: 8,
                  minHeight: 8,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> widgetOptions = <Widget>[
      HomeTab(studentName: _studentName),
      const StudyMaterialPage(),
      Container(),
      const TestsPage(),
      const StudentPyqsPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'SaiLearn',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none),
                onPressed: _showNotificationsPopup,
              ),
              if (_hasUnreadNotifications)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 8,
                      minHeight: 8,
                    ),
                  ),
                ),
            ],
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StudentProfilePage(),
                ),
              );
            },
            child: const CircleAvatar(child: Text('A')),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: widgetOptions.elementAt(_selectedIndex),
      bottomNavigationBar: BottomAppBar(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.home, 'Home', 0),
            _buildNavItem(Icons.menu_book, 'Material', 1),
            _buildNavItem(Icons.lightbulb_outline, 'AI Doubt', 2),
            _buildNavItem(Icons.assignment, 'Tests', 3, hasNotification: _hasUnreadTests),
            _buildNavItem(Icons.history, 'PYQs', 4),
          ],
        ),
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  final String? studentName;
  const HomeTab({super.key, this.studentName});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome back,',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Text(
            '${studentName ?? 'Ansh'}!',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: ExpansionTile(
              leading: const Icon(Icons.assignment_ind_outlined),
              title: const Text('Attendance Report'),
              children: <Widget>[
                ListTile(
                  title: Text('Details about attendance will be shown here.'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Lectures Watched',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  LinearPercentIndicator(
                    lineHeight: 8.0,
                    percent: 0.6,
                    backgroundColor: Colors.grey[300],
                    progressColor: Colors.green,
                    barRadius: const Radius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  const Text('60% of lectures completed'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Subject Mastery',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  CircularPercentIndicator(
                    radius: 30.0,
                    lineWidth: 5.0,
                    percent: 0.85,
                    center: const Text('85%'),
                    progressColor: Colors.green,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
