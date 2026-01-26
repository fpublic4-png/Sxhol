import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;
import 'student_profile_page.dart';
import 'student_notifications_popup.dart';
import 'tests_page.dart';
import 'student_pyqs_page.dart';
import 'study_material_page.dart';
import 'attendance_report_card.dart';
import 'lecture_progress_card.dart';
import 'previous_test_results.dart';
import 'subject_mastery_chart.dart';
import 'todo_list_popup.dart';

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
  String? _schoolId;
  String? _schoolName;
  bool _hasUnreadNotifications = false;
  bool _hasUnreadTests = false;

  @override
  void initState() {
    super.initState();
    _fetchStudentData();
  }

  Future<void> _fetchStudentData() async {
    try {
      developer.log('Fetching student data...', name: 'myapp.student_dashboard');
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final schoolId = prefs.getString('selectedSchoolId');
      final schoolName = prefs.getString('selectedSchoolName');
      if (userId == null) {
        developer.log('User ID not found in SharedPreferences', name: 'myapp.student_dashboard', level: 1000);
        return;
      }

      final studentQuery = await FirebaseFirestore.instance
          .collection('students')
          .where('studentId', isEqualTo: userId)
          .where('schoolId', isEqualTo: schoolId)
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
            _schoolId = schoolId;
            _schoolName = schoolName;
          });
          _checkUnreadNotifications();
          _checkUnreadTests();
        }
      } else {
        developer.log('No student document found for studentId: $userId and schoolId: $schoolId', name: 'myapp.student_dashboard', level: 900);
      }
    } catch (e, s) {
      developer.log('Error fetching student data', name: 'myapp.student_dashboard', error: e, stackTrace: s);
    }
  }

  void _showTodoListPopup() {
    showDialog(
      context: context,
      builder: (context) => TodoListPopup(onClose: () => Navigator.of(context).pop()),
    );
  }

  Future<void> _checkUnreadNotifications() async {
    if (_schoolId == null) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final lastReadTimestamp = prefs.getString('lastReadNotificationTimestamp');

      Query query = FirebaseFirestore.instance
          .collection('notifications')
          .where('schoolId', isEqualTo: _schoolId)
          .where('user', isEqualTo: 'student');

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
          backgroundColor: Colors.transparent,
          elevation: 0,
          content: StudentNotificationsPopup(schoolId: _schoolId!, studentClass: _studentClass!, studentSection: _studentSection!),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        );
      },
    ).then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('lastReadNotificationTimestamp', DateTime.now().millisecondsSinceEpoch.toString());
      _checkUnreadNotifications();
    });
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

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/school_selection', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> widgetOptions = <Widget>[
      HomeTab(studentName: _studentName, studentId: _studentDocumentId, schoolName: _schoolName, schoolId: _schoolId),
      const StudyMaterialPage(),
      const TestsPage(),
      const StudentPyqsPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(_schoolName ?? 'SaiLearn', style: const TextStyle(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
        actions: [
          InkWell(
            onTap: _showTodoListPopup,
            customBorder: const CircleBorder(),
            child: const Padding(
              padding: EdgeInsets.all(12.0),
              child: Icon(Icons.playlist_add_check),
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
                MaterialPageRoute(
                  builder: (context) => StudentProfilePage(logoutAction: _logout),
                ),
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
  final String? schoolName;
  final String? schoolId;

  const HomeTab({
    super.key,
    this.studentName,
    this.studentId,
    this.schoolName,
    this.schoolId,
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
          if (schoolName != null) ...[
            const SizedBox(height: 8),
            Text(
              schoolName!,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 24),
          if (studentId != null)
            AttendanceReportCard(studentId: studentId!, schoolId: schoolId)
          else
            const Card(child: ListTile(title: Text('Loading attendance...'))),
          const SizedBox(height: 16),
          if (studentId != null)
            LectureProgressCard(studentId: studentId!)
          else
            const Card(child: ListTile(title: Text('Loading lectures progress...'))),
          const SizedBox(height: 16),
          if (studentId != null)
            SubjectMasteryChart(studentId: studentId!)
          else
            const Card(child: ListTile(title: Text('Loading subject mastery...'))),
          const SizedBox(height: 16),
          if (studentId != null)
            PreviousTestResults(studentId: studentId!)
          else
            const Card(child: ListTile(title: Text('Loading test results...'))),
        ],
      ),
    );
  }
}
