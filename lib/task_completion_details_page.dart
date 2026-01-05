import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;

class StudentCompletionStatus {
  final String studentName;
  final bool isCompleted;

  StudentCompletionStatus({required this.studentName, required this.isCompleted});
}

class TaskCompletionDetailsPage extends StatefulWidget {
  final String taskId;
  final String taskDescription;
  final String subject;
  final String className;
  final String section;

  const TaskCompletionDetailsPage({
    super.key,
    required this.taskId,
    required this.taskDescription,
    required this.subject,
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

  Future<List<StudentCompletionStatus>> _fetchStudentCompletionStatus() async {
    try {
      // 1. Determine if the task's subject is compulsory for the class.
      final classAndSection = '${widget.className}-${widget.section}';
      final subjectConfigDoc = await FirebaseFirestore.instance
          .collection('subject_configurations')
          .doc(classAndSection)
          .get();

      List<String> compulsorySubjects = [];
      if (subjectConfigDoc.exists && subjectConfigDoc.data()!.containsKey('compulsorySubjects')) {
        compulsorySubjects = List<String>.from(subjectConfigDoc.data()!['compulsorySubjects']);
      }
      final bool isSubjectCompulsory = compulsorySubjects.contains(widget.subject);

      // 2. Get all students in the class.
      final studentsSnapshot = await FirebaseFirestore.instance
          .collection('students')
          .where('class', isEqualTo: widget.className)
          .where('section', isEqualTo: widget.section)
          .get();

      if (studentsSnapshot.docs.isEmpty) {
        return [];
      }

      // 3. Filter this list down to only students for whom the task is relevant.
      final List<DocumentSnapshot> relevantStudents = [];
      for (final studentDoc in studentsSnapshot.docs) {
        final studentData = studentDoc.data() as Map<String, dynamic>;
        if (isSubjectCompulsory) {
          relevantStudents.add(studentDoc);
        } else {
          final List<String> selectedSubjects = 
              List<String>.from(studentData['selected_subjects'] ?? []);
          if (selectedSubjects.contains(widget.subject)) {
            relevantStudents.add(studentDoc);
          }
        }
      }

      if (relevantStudents.isEmpty) {
          developer.log('No students found for this subject.', name: 'myapp.task_details');
          return [];
      }

      // 4. For each RELEVANT student, check their completion status in parallel.
      final List<Future<StudentCompletionStatus>> statusFutures = relevantStudents.map((studentDoc) async {
        final studentId = studentDoc.id;
        // Correctly cast the data to a Map before accessing its properties.
        final studentData = studentDoc.data() as Map<String, dynamic>;
        final studentName = studentData['name'] as String? ?? 'Unknown Student';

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
          // Also cast here to be safe.
          isCompleted = (taskData as Map<String, dynamic>)['isCompleted'] as bool? ?? false;
        }

        return StudentCompletionStatus(studentName: studentName, isCompleted: isCompleted);
      }).toList();

      // 5. Wait for all checks to complete and sort the list.
      final List<StudentCompletionStatus> statusList = await Future.wait(statusFutures);
      statusList.sort((a, b) => a.studentName.compareTo(b.studentName));

      return statusList;
    } catch (e, s) {
      developer.log(
        'Error fetching student completion status',
        name: 'myapp.task_details',
        error: e,
        stackTrace: s,
      );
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
              '${widget.subject}: ${widget.taskDescription}',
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
                  return const Center(child: Text('No students are assigned this subject.'));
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
