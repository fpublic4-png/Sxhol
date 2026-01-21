import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class TeacherNotificationsPopup extends StatelessWidget {
  final String schoolId;

  const TeacherNotificationsPopup({super.key, required this.schoolId});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Notifications for Teachers'),
      content: SizedBox(
        width: double.maxFinite,
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('notifications')
              .where('schoolId', isEqualTo: schoolId)
              .where('recipient', isEqualTo: 'teachers')
              .orderBy('timestamp', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Something went wrong'));
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.data!.docs.isEmpty) {
              return const Center(child: Text('No notifications found for your school.'));
            }

            return ListView.builder(
              itemCount: snapshot.data!.docs.length,
              itemBuilder: (context, index) {
                final doc = snapshot.data!.docs[index];
                final data = doc.data() as Map<String, dynamic>;

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8.0),
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  child: ListTile(
                    leading: const Icon(Icons.campaign, color: Colors.blueAccent),
                    title: Text(
                      data['title'] ?? 'No Title',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(data['message'] ?? 'No Message'),
                    trailing: Text(
                      data.containsKey('timestamp') && data['timestamp'] != null
                          ? DateFormat('MMM d, hh:mm a').format((data['timestamp'] as Timestamp).toDate())
                          : '',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close', style: TextStyle(color: Colors.green)),
        ),
      ],
    );
  }
}
