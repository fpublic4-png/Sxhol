import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StudentNotificationsPopup extends StatefulWidget {
  const StudentNotificationsPopup({super.key});

  @override
  State<StudentNotificationsPopup> createState() => _StudentNotificationsPopupState();
}

class _StudentNotificationsPopupState extends State<StudentNotificationsPopup>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _studentClass;
  String? _studentSection;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadStudentData();
  }

  Future<void> _loadStudentData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final studentQuery = await FirebaseFirestore.instance
          .collection('students')
          .where('studentId', isEqualTo: userId)
          .limit(1)
          .get();

      if (studentQuery.docs.isNotEmpty) {
        final studentData = studentQuery.docs.first.data();
        if (mounted) {
          setState(() {
            _studentClass = studentData['class'];
            _studentSection = studentData['section'];
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      // Optionally show an error message
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.9,
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(20),
      ),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                TabBar(
                  controller: _tabController,
                  labelColor: Colors.green,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: Colors.green,
                  tabs: const [
                    Tab(text: 'Notifications'),
                    Tab(text: 'Homework'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      NotificationsList(studentClass: _studentClass, studentSection: _studentSection),
                      HomeworkList(studentClass: _studentClass, studentSection: _studentSection),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class NotificationsList extends StatelessWidget {
  final String? studentClass;
  final String? studentSection;
  const NotificationsList({super.key, required this.studentClass, required this.studentSection});

  @override
  Widget build(BuildContext context) {
    if (studentClass == null || studentSection == null) {
      return const Center(child: Text("Could not load student data."));
    }
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('notifications')
          .where('class', isEqualTo: studentClass)
          .where('section', isEqualTo: studentSection)
          .snapshots(),
      builder: (context, classNotificationsSnapshot) {
        if (classNotificationsSnapshot.hasError) {
          return const Center(child: Text('Something went wrong'));
        }

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('notifications')
              .where('class', isEqualTo: 'All')
              .snapshots(),
          builder: (context, globalNotificationsSnapshot) {
            if (globalNotificationsSnapshot.hasError) {
              return const Center(child: Text('Something went wrong'));
            }

            if (classNotificationsSnapshot.connectionState == ConnectionState.waiting ||
                globalNotificationsSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final classNotifications = classNotificationsSnapshot.data?.docs ?? [];
            final globalNotifications = globalNotificationsSnapshot.data?.docs ?? [];

            final allNotifications = [...classNotifications, ...globalNotifications];

            allNotifications.sort((a, b) {
              final aData = a.data() as Map<String, dynamic>;
              final bData = b.data() as Map<String, dynamic>;
              final aTimestamp = aData['timestamp'] as Timestamp?;
              final bTimestamp = bData['timestamp'] as Timestamp?;
              if (aTimestamp == null && bTimestamp == null) return 0;
              if (aTimestamp == null) return 1;
              if (bTimestamp == null) return -1;
              return bTimestamp.compareTo(aTimestamp);
            });

            return ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: allNotifications.length,
              itemBuilder: (context, index) {
                final notification = allNotifications[index];
                final data = notification.data() as Map<String, dynamic>;
                final bool isRead = data['isRead'] ?? false;

                return Opacity(
                  opacity: isRead ? 0.6 : 1.0,
                  child: Card(
                    margin: const EdgeInsets.symmetric(vertical: 8.0),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.notifications, color: Colors.green),
                      title: Text(data['title'] ?? 'No Title',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(data['body'] ?? 'No Body'),
                      trailing: Text(
                        data.containsKey('timestamp') && data['timestamp'] != null
                            ? DateFormat('MMM d').format((data['timestamp'] as Timestamp).toDate())
                            : '',
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      onTap: () {
                        if (!isRead) {
                          notification.reference.update({'isRead': true});
                        }
                      },
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class HomeworkList extends StatelessWidget {
  final String? studentClass;
  final String? studentSection;
  const HomeworkList({super.key, required this.studentClass, required this.studentSection});

  @override
  Widget build(BuildContext context) {
    if (studentClass == null || studentSection == null) {
      return const Center(child: Text("Could not load student data."));
    }
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('homework')
          .where('class', isEqualTo: studentClass)
          .where('section', isEqualTo: studentSection)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Something went wrong'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final homeworks = snapshot.data!.docs;
        homeworks.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aDueDateStr = aData['dueDate'] as String?;
          final bDueDateStr = bData['dueDate'] as String?;
          if (aDueDateStr == null && bDueDateStr == null) return 0;
          if (aDueDateStr == null) return 1;
          if (bDueDateStr == null) return -1;
          try {
            final aDueDate = DateFormat('yyyy-MM-dd').parse(aDueDateStr);
            final bDueDate = DateFormat('yyyy-MM-dd').parse(bDueDateStr);
            return bDueDate.compareTo(aDueDate);
          } catch (e) {
            return 0;
          }
        });

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: homeworks.length,
          itemBuilder: (context, index) {
            final homework = homeworks[index];
            final data = homework.data() as Map<String, dynamic>;

            String formattedDueDate = 'N/A';
            if (data.containsKey('dueDate') && data['dueDate'] != null) {
              try {
                 final date = DateFormat('yyyy-MM-dd').parse(data['dueDate']);
                 formattedDueDate = DateFormat('MMM d, yyyy').format(date);
              } catch (e) {
                  // Do nothing, keep N/A
              }
            }

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8.0),
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListTile(
                leading:
                    const Icon(Icons.assignment, color: Colors.orangeAccent),
                title: Text(data['title'] ?? 'No Title',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data['description'] ?? 'No Description'),
                    const SizedBox(height: 4),
                    Text(
                      'Due: $formattedDueDate',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.redAccent),
                    ),
                  ],
                ),
                trailing: Text(
                  data['subject'] ?? '',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
