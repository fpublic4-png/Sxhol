import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;

// A model class to represent a student's view of a daily task.
class StudentDailyTask {
  final String dailyTaskId;
  final String task;
  final String subject;
  bool isCompleted;

  StudentDailyTask({
    required this.dailyTaskId,
    required this.task,
    required this.subject,
    required this.isCompleted,
  });
}

class DailyTasksPopup extends StatefulWidget {
  final String? studentId;

  const DailyTasksPopup({super.key, required this.studentId});

  @override
  _DailyTasksPopupState createState() => _DailyTasksPopupState();
}

class _DailyTasksPopupState extends State<DailyTasksPopup> {
  Future<List<StudentDailyTask>>? _tasksFuture;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.studentId == null) {
      _errorMessage = "No student ID provided.";
    } else {
      _tasksFuture = _fetchStudentAndDailyTasks();
    }
  }

  // This function is updated to only fetch tasks relevant to the student's selected subjects.
  Future<List<StudentDailyTask>> _fetchStudentAndDailyTasks() async {
    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

      // 1. Get student data, including class, section, and selected subjects.
      final studentDoc = await FirebaseFirestore.instance
          .collection('students')
          .doc(widget.studentId)
          .get();

      if (!studentDoc.exists) {
        throw Exception('Student not found.');
      }
      final studentData = studentDoc.data()!;
      final studentClass = studentData['class'];
      final studentSection = studentData['section'];

      // Get the student's optional selected subjects.
      List<String> selectedSubjects = [];
      if (studentData.containsKey('selected_subjects') &&
          (studentData['selected_subjects'] as List).isNotEmpty) {
        selectedSubjects = List<String>.from(studentData['selected_subjects']);
      }

      // Get the compulsory subjects for the student's class.
      final classAndSection = '$studentClass-$studentSection';
      final subjectConfigDoc = await FirebaseFirestore.instance
          .collection('subject_configurations')
          .doc(classAndSection)
          .get();
      List<String> compulsorySubjects = [];
      if (subjectConfigDoc.exists && subjectConfigDoc.data()!.containsKey('compulsorySubjects')) {
          compulsorySubjects = List<String>.from(subjectConfigDoc.data()!['compulsorySubjects']);
      }

      // Combine compulsory and selected subjects into a single list of relevant subjects.
      final allRelevantSubjects = {...compulsorySubjects, ...selectedSubjects}.toList();

      // If the student has no relevant subjects, there's no need to query for tasks.
      if (allRelevantSubjects.isEmpty) {
        developer.log('Student has no selected or compulsory subjects. No tasks to show.', name: 'myapp.daily_tasks');
        return [];
      }

      // 2. Get the master list of daily tasks, filtered by the student's relevant subjects.
      final dailyTasksSnapshot = await FirebaseFirestore.instance
          .collection('daily_tasks')
          .where('date', isEqualTo: today)
          .where('class_name', isEqualTo: studentClass)
          .where('section', isEqualTo: studentSection)
          .where('subject', whereIn: allRelevantSubjects) // The key filtering step!
          .get();
      final dailyTasksDocs = dailyTasksSnapshot.docs;

      if (dailyTasksDocs.isEmpty) {
        return [];
      }

      // 3. Get the student's existing task records for today.
      final studentTasksRef = FirebaseFirestore.instance
          .collection('students')
          .doc(widget.studentId)
          .collection('student_tasks');
      final studentTasksSnapshot =
          await studentTasksRef.where('date', isEqualTo: today).get();

      final Map<String, bool> studentTasksMap = {
        for (var doc in studentTasksSnapshot.docs)
          doc.data()['dailyTaskId']: doc.data()['isCompleted']
      };

      // 4. Initialize any tasks that the student doesn't have a record for yet.
      WriteBatch? batch;
      for (final taskDoc in dailyTasksDocs) {
        if (!studentTasksMap.containsKey(taskDoc.id)) {
          batch ??= FirebaseFirestore.instance.batch();
          final newStudentTaskRef = studentTasksRef.doc();
          batch.set(newStudentTaskRef, {
            'dailyTaskId': taskDoc.id,
            'date': today,
            'isCompleted': false,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
          studentTasksMap[taskDoc.id] = false;
        }
      }

      if (batch != null) {
        await batch.commit();
      }

      // 5. Merge the master list with the student's list to create the final list for the UI.
      return dailyTasksDocs.map((taskDoc) {
        final taskData = taskDoc.data();
        return StudentDailyTask(
          dailyTaskId: taskDoc.id,
          task: taskData['task'] ?? 'Untitled Task',
          subject: taskData['subject'] ?? 'No Subject',
          isCompleted: studentTasksMap[taskDoc.id] ?? false,
        );
      }).toList();
    } catch (e, s) {
      developer.log('Error fetching daily tasks',
          error: e, stackTrace: s, name: 'myapp.daily_tasks');
      setState(() {
        _errorMessage = 'An error occurred while fetching tasks: $e';
      });
      return [];
    }
  }


  Future<void> _updateStudentTask(
      StudentDailyTask task, bool isCompleted, BuildContext context) async {
    if (widget.studentId == null) return;

    final studentTasksRef = FirebaseFirestore.instance
        .collection('students')
        .doc(widget.studentId)
        .collection('student_tasks');

    try {
      final querySnapshot = await studentTasksRef
          .where('dailyTaskId', isEqualTo: task.dailyTaskId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final docId = querySnapshot.docs.first.id;
        await studentTasksRef.doc(docId).update({
          'isCompleted': isCompleted,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      } else {
        await studentTasksRef.add({
          'dailyTaskId': task.dailyTaskId,
          'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
          'isCompleted': isCompleted,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }

      setState(() {
        task.isCompleted = isCompleted;
      });
    } catch (error, stackTrace) {
      developer.log('Error updating task',
          error: error, stackTrace: stackTrace, name: 'myapp.daily_tasks');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating task: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        task.isCompleted = !isCompleted;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text(
                'Today\'s To-Do List',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            const Divider(),
            Expanded(
              child: _errorMessage != null
                  ? Center(
                      child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(_errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red)),
                    ))
                  : FutureBuilder<List<StudentDailyTask>>(
                      future: _tasksFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (snapshot.hasError) {
                          return Center(
                              child: Text('Error: ${snapshot.error}'));
                        }
                        if (!snapshot.hasData || snapshot.data!.isEmpty) {
                          return const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_circle_outline,
                                    size: 60, color: Colors.green),
                                SizedBox(height: 16),
                                Text('No tasks for today. Great job!',
                                    style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          );
                        }

                        final tasks = snapshot.data!;
                        return ListView.builder(
                          itemCount: tasks.length,
                          itemBuilder: (context, index) {
                            final task = tasks[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                  vertical: 6.0, horizontal: 12.0),
                              child: CheckboxListTile(
                                title: Text(task.task),
                                subtitle: Text(task.subject),
                                value: task.isCompleted,
                                onChanged: (bool? value) {
                                  if (value != null) {
                                    _updateStudentTask(task, value, context);
                                  }
                                },
                                controlAffinity: ListTileControlAffinity.leading,
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
