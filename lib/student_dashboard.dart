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
import 'package:intl/intl.dart';
import 'daily_tasks_popup.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedIndex = 0;
  String? _studentName;
  String? _studentDocumentId;
  String? _studentClass;
  String? _studentSection;
  bool _hasUnreadNotifications = false;
  bool _hasUnreadTasks = false;
  bool _hasUnreadTests = false;

  @override
  void initState() {
    super.initState();
    _fetchStudentDataAndTasks();
    _checkUnreadNotifications();
    _checkUnreadTests();
  }

  Future<void> _fetchStudentDataAndTasks() async {
    await _fetchStudentData();
    if (_studentDocumentId != null && _studentClass != null && _studentSection != null) {
      _showDailyTasksPopupIfNeeded();
      _checkUnreadTasks();
    }
  }

  Future<void> _fetchStudentData() async {
    try {
      developer.log('Fetching student data...', name: 'myapp.student_dashboard');
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      if (userId == null) {
        developer.log('User ID not found in SharedPreferences', name: 'myapp.student_dashboard', level: 1000);
        return;
      }

      final studentQuery = await FirebaseFirestore.instance
          .collection('students')
          .where('studentId', isEqualTo: userId)
          .limit(1)
          .get();

      if (studentQuery.docs.isNotEmpty) {
        final studentDoc = studentQuery.docs.first;
        final studentData = studentDoc.data();
        if (mounted) {
          setState(() {
            _studentDocumentId = studentDoc.id;
            _studentName = studentData['name'] ?? 'Student';
            _studentClass = studentData['class'];
            _studentSection = studentData['section'];
          });
        }
      } else {
        developer.log('No student document found for studentId: $userId', name: 'myapp.student_dashboard', level: 900);
      }
    } catch (e, s) {
      developer.log('Error fetching student data', name: 'myapp.student_dashboard', error: e, stackTrace: s);
    }
  }

  Future<void> _showDailyTasksPopupIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final lastShownDate = prefs.getString('lastTasksPopupDate');
    final currentDate = DateFormat('yyyy-MM-dd').format(DateTime.now());

    if (lastShownDate != currentDate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showDailyTasksPopup();
        prefs.setString('lastTasksPopupDate', currentDate);
      });
    }
  }

  void _showDailyTasksPopup() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return DailyTasksPopup(
          studentId: _studentDocumentId,
        );
      },
    ).then((_) => _checkUnreadTasks());
  }

  Future<void> _checkUnreadTasks() async {
    if (_studentDocumentId == null) return;

    final String today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    try {
      final dailyTasksSnapshot = await FirebaseFirestore.instance
          .collection('daily_tasks')
          .where('class_name', isEqualTo: _studentClass)
          .where('section', isEqualTo: _studentSection)
          .where('date', isEqualTo: today)
          .get();

      final totalTasks = dailyTasksSnapshot.docs.length;
      if (totalTasks == 0) {
        if (mounted) setState(() => _hasUnreadTasks = false);
        return;
      }

      final studentTasksSnapshot = await FirebaseFirestore.instance
          .collection('students')
          .doc(_studentDocumentId)
          .collection('student_tasks')
          .where('date', isEqualTo: today)
          .where('isCompleted', isEqualTo: true)
          .get();

      final completedTasks = studentTasksSnapshot.docs.length;

      if (mounted) {
        setState(() {
          _hasUnreadTasks = completedTasks < totalTasks;
        });
      }
    } catch (e, s) {
      developer.log(
        'Error checking unread tasks',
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
    if (mounted) {
      setState(() {
        _hasUnreadTests = false; // Placeholder
      });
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

  Widget _buildNavItem(IconData icon, String label, int index, {bool hasNotification = false}) {
    final isSelected = _selectedIndex == index;
    final Color itemColor = isSelected ? Colors.green : Colors.grey;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _onItemTapped(index),
      child: Center(
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeIn,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              decoration: BoxDecoration(
                color: isSelected ? Colors.green.withOpacity(0.15) : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: itemColor, size: 24),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: TextStyle(color: itemColor, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            if (hasNotification)
              Positioned(
                top: -2,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                  constraints: const BoxConstraints(minWidth: 8, minHeight: 8),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> widgetOptions = <Widget>[
      HomeTab(studentName: _studentName, studentId: _studentDocumentId),
      const StudyMaterialPage(),
      const TestsPage(),
      const StudentPyqsPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        // 1. Reverted title to use default AppBar text color for visibility.
        title: const Text('SaiLearn', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          InkWell(
            onTap: _showDailyTasksPopup,
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  // 2. Reverted icon to use default AppBar icon color.
                  const Icon(Icons.playlist_add_check),
                  if (_hasUnreadTasks)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                        constraints: const BoxConstraints(minWidth: 8, minHeight: 8),
                      ),
                    ),
                ],
              ),
            ),
          ),
          InkWell(
            onTap: _showNotificationsPopup,
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  // 3. Reverted icon to use default AppBar icon color.
                  const Icon(Icons.notifications_none),
                  if (_hasUnreadNotifications)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                        constraints: const BoxConstraints(minWidth: 8, minHeight: 8),
                      ),
                    ),
                ],
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const StudentProfilePage()),
              );
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: CircleAvatar(
                child: Text('A'), // Placeholder
              ),
            ),
          ),
        ],
      ),
      body: widgetOptions.elementAt(_selectedIndex),
      bottomNavigationBar: BottomAppBar(
        child: Row(
          children: [
            Expanded(child: _buildNavItem(Icons.home, 'Home', 0)),
            Expanded(child: _buildNavItem(Icons.menu_book, 'Material', 1)),
            Expanded(child: _buildNavItem(Icons.assignment, 'Tests', 2, hasNotification: _hasUnreadTests)),
            Expanded(child: _buildNavItem(Icons.history, 'PYQs', 3)),
          ],
        ),
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  final String? studentName;
  final String? studentId;

  const HomeTab({
    super.key,
    this.studentName,
    this.studentId,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Welcome back,', style: Theme.of(context).textTheme.headlineSmall),
          Text('${studentName ?? 'Ansh'}!', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.green)),
          const SizedBox(height: 24),
          if (studentId != null)
            AttendanceReportCard(studentId: studentId!)
          else
            const Card(child: ListTile(title: Text('Loading attendance...'))),
          const SizedBox(height: 16),
          if (studentId != null)
            LecturesReportCard(studentId: studentId!)
          else
            const Card(child: ListTile(title: Text('Loading lectures progress...'))),
        ],
      ),
    );
  }
}
