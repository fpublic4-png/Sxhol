import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;
import 'student_profile_page.dart';
import 'notifications_popup.dart';
import 'tests_page.dart';
import 'student_pyqs_page.dart';
import 'study_material_page.dart';
import 'attendance_report_card.dart';
import 'lectures_report_card.dart';
import 'todo_list_popup.dart'; // Import the new popup
import 'package:intl/intl.dart'; // Import the intl package

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedIndex = 0;
  String? _studentName;
  String? _studentDocumentId;
  bool _hasUnreadNotifications = false;
  bool _hasUnreadTests = false;
  bool _showTodoList = false; // Add this line

  @override
  void initState() {
    super.initState();
    _fetchStudentData();
    _checkUnreadNotifications();
    _checkUnreadTests();
    _checkTodoList(); // Add this line
  }

  // Add this function
  Future<void> _checkTodoList() async {
    final prefs = await SharedPreferences.getInstance();
    final lastShownDate = prefs.getString('lastTodoListShownDate');
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    if (lastShownDate != today) {
      setState(() {
        _showTodoList = true;
      });
      await prefs.setString('lastTodoListShownDate', today);
    }
  }

  // Add this function
  void _toggleTodoList() {
    setState(() {
      _showTodoList = !_showTodoList;
    });
  }


  Future<void> _fetchStudentData() async {
    try {
      developer.log(
        'Fetching student data...',
        name: 'myapp.student_dashboard',
      );
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      if (userId == null) {
        developer.log(
          'User ID not found in SharedPreferences',
          name: 'myapp.student_dashboard',
          level: 1000,
        );
        return;
      }
      developer.log(
        'Retrieved userId from SharedPreferences: $userId',
        name: 'myapp.student_dashboard',
      );

      final studentQuery = await FirebaseFirestore.instance
          .collection('students')
          .where('studentId', isEqualTo: userId)
          .limit(1)
          .get();

      if (studentQuery.docs.isNotEmpty) {
        final studentDoc = studentQuery.docs.first;
        final studentDocumentId = studentDoc.id;
        final studentName = studentDoc.data()['name'] ?? 'Student';

        developer.log(
          'Found student document! Document ID: $studentDocumentId, Name: $studentName',
          name: 'myapp.student_dashboard',
        );

        if (mounted) {
          setState(() {
            _studentDocumentId = studentDocumentId;
            _studentName = studentName;
          });
        }
      } else {
        developer.log(
          'No student document found for studentId: $userId',
          name: 'myapp.student_dashboard',
          level: 900,
        );
      }
    } catch (e, s) {
      developer.log(
        'Error fetching student data',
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
    setState(() {
      _selectedIndex = index;
    });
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

  Widget _buildNavItem(
    IconData icon,
    String label,
    int index, {
    bool hasNotification = false,
  }) {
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
                constraints: const BoxConstraints(minWidth: 8, minHeight: 8),
              ),
            ),
        ],
      ),
    );
  }

 @override
  Widget build(BuildContext context) {
    developer.log(
      'Building StudentDashboard. StudentDocumentId: $_studentDocumentId',
      name: 'myapp.student_dashboard',
    );

    final List<Widget> widgetOptions = <Widget>[
      HomeTab(studentName: _studentName, studentId: _studentDocumentId),
      const StudyMaterialPage(),
      const TestsPage(),
      const StudentPyqsPage(),
    ];

    return Stack( // Wrap with a Stack
      children: [
        Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text(
              'SaiLearn',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton( // Add this IconButton
                icon: const Icon(Icons.playlist_add_check),
                onPressed: _toggleTodoList,
              ),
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
                _buildNavItem(
                  Icons.assignment,
                  'Tests',
                  2,
                  hasNotification: _hasUnreadTests,
                ),
                _buildNavItem(Icons.history, 'PYQs', 3),
              ],
            ),
          ),
        ),
        if (_showTodoList) // Add this conditional UI
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TodoListPopup(
              onClose: _toggleTodoList,
            ),
          ),
      ],
    );
  }
}

class HomeTab extends StatelessWidget {
  final String? studentName;
  final String? studentId;
  const HomeTab({super.key, this.studentName, this.studentId});

  @override
  Widget build(BuildContext context) {
    developer.log(
      'Building HomeTab. Received studentId: $studentId',
      name: 'myapp.home_tab',
    );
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
          if (studentId != null)
            AttendanceReportCard(studentId: studentId!)
          else
            const Card(child: ListTile(title: Text('Loading attendance...'))),
          const SizedBox(height: 16),
          if (studentId != null)
            LecturesReportCard(studentId: studentId!)
          else
            const Card(
              child: ListTile(title: Text('Loading lectures progress...')),
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
