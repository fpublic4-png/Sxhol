import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;

// Model to hold the merged student and completion data.
class StudentCompletionStatus {
  final String studentName;
  final bool isCompleted;

  StudentCompletionStatus({required this.studentName, required this.isCompleted});
}

class TaskCompletionDetailsPage extends StatefulWidget {
  final String taskId;
  final String taskDescription;
  final String className;
  final String section;

  const TaskCompletionDetailsPage({
    super.key,
    required this.taskId,
    required this.taskDescription,
    required this.className,
    required this.section,
  });

  @override
  _TaskCompletionDetailsPageState createState() =>
      _TaskCompletionDetailsPageState();
}

class _TaskCompletionDetailsPageState extends State<TaskCompletionDetailsPage> {
  Future<List<StudentCompletionStatus>>? _studentsStatusFuture;

  @override
  void initState() {
    super.initState();
    _studentsStatusFuture = _fetchStudentCompletionStatus();
  }

  // This function is updated to avoid collectionGroup queries and prevent index errors.
  Future<List<StudentCompletionStatus>> _fetchStudentCompletionStatus() async {
    try {
      // 1. Get all students in the class.
      final studentsSnapshot = await FirebaseFirestore.instance
          .collection('students')
          .where('class', isEqualTo: widget.className)
          .where('section', isEqualTo: widget.section)
          .get();

      if (studentsSnapshot.docs.isEmpty) {
        return []; // No students in this class.
      }

      final students = studentsSnapshot.docs;

      // 2. For each student, check their completion status for the specific task.
      // This runs all the database checks in parallel for better performance.
      final List<Future<StudentCompletionStatus>> statusFutures = students.map((studentDoc) async {
        final studentId = studentDoc.id;
        final studentName = studentDoc.data()['name'] as String? ?? 'Unknown Student';

        // Query the individual student's subcollection.
        final studentTaskSnapshot = await FirebaseFirestore.instance
            .collection('students')
            .doc(studentId)
            .collection('student_tasks')
            .where('dailyTaskId', isEqualTo: widget.taskId)
            .limit(1)
            .get();

        bool isCompleted = false;
        if (studentTaskSnapshot.docs.isNotEmpty) {
          final taskData = studentTaskSnapshot.docs.first.data();
          isCompleted = taskData['isCompleted'] as bool? ?? false;
        }

        return StudentCompletionStatus(studentName: studentName, isCompleted: isCompleted);
      }).toList();

      // 3. Wait for all the parallel checks to complete.
      final List<StudentCompletionStatus> statusList = await Future.wait(statusFutures);

      // 4. Sort the final list alphabetically by student name.
      statusList.sort((a, b) => a.studentName.compareTo(b.studentName));

      return statusList;
    } catch (e, s) {
      developer.log(
        'Error fetching student completion status',
        name: 'myapp.task_details',
        error: e,
        stackTrace: s,
      );
      // Propagate the error to be handled by the FutureBuilder.
      throw Exception('Failed to load student statuses: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Completion Status'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              widget.taskDescription,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
          const Divider(),
          Expanded(
            child: FutureBuilder<List<StudentCompletionStatus>>(
              future: _studentsStatusFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        'Error: ${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No students found in this class.'));
                }

                final students = snapshot.data!;
                return ListView.builder(
                  itemCount: students.length,
                  itemBuilder: (context, index) {
                    final student = students[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                      child: ListTile(
                        title: Text(student.studentName),
                        trailing: student.isCompleted
                            ? const Icon(Icons.check_circle, color: Colors.green)
                            : const Icon(Icons.cancel, color: Colors.red),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
