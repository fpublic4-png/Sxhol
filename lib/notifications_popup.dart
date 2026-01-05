import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class NotificationsPopup extends StatefulWidget {
  const NotificationsPopup({super.key});

  @override
  State<NotificationsPopup> createState() => _NotificationsPopupState();
}

class _NotificationsPopupState extends State<NotificationsPopup>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
      child: Column(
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
              children: const [
                NotificationsList(),
                HomeworkList(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class NotificationsList extends StatelessWidget {
  const NotificationsList({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('notifications')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Something went wrong'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final notifications = snapshot.data!.docs;

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final notification = notifications[index];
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
  }
}

class HomeworkList extends StatelessWidget {
  const HomeworkList({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('homework')
          .orderBy('dueDate', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Something went wrong'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final homeworks = snapshot.data!.docs;

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: homeworks.length,
          itemBuilder: (context, index) {
            final homework = homeworks[index];
            final data = homework.data() as Map<String, dynamic>;

            String formattedDueDate = 'N/A';
            if (data.containsKey('dueDate') && data['dueDate'] != null) {
              if (data['dueDate'] is Timestamp) {
                formattedDueDate = DateFormat('MMM d, yyyy')
                    .format((data['dueDate'] as Timestamp).toDate());
              } else if (data['dueDate'] is String) {
                try {
                  final date = DateTime.parse(data['dueDate']);
                  formattedDueDate = DateFormat('MMM d, yyyy').format(date);
                } catch (e) {
                  // Do nothing, keep N/A
                }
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
