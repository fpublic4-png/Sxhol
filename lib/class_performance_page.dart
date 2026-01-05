import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;
import 'package:intl/intl.dart';

// A model to hold the calculated performance data for a single student.
class StudentPerformanceData {
  final String studentId;
  final String studentName;
  final int totalTasks;
  final int completedTasks;

  StudentPerformanceData({
    required this.studentId,
    required this.studentName,
    required this.totalTasks,
    required this.completedTasks,
  });

  double get completionRate => totalTasks == 0 ? 0.0 : completedTasks / totalTasks;
}

class ClassPerformancePage extends StatefulWidget {
  const ClassPerformancePage({super.key});

  @override
  _ClassPerformancePageState createState() => _ClassPerformancePageState();
}

class _ClassPerformancePageState extends State<ClassPerformancePage> {
  Future<List<StudentPerformanceData>>? _performanceDataFuture;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _performanceDataFuture = _fetchClassPerformanceData();
  }

  Future<List<StudentPerformanceData>> _fetchClassPerformanceData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final teacherId = prefs.getString('teacherId');
      if (teacherId == null) throw Exception('Session expired. Please log in again.');

      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('teacherId', isEqualTo: teacherId)
          .limit(1)
          .get();
      if (teacherQuery.docs.isEmpty) throw Exception('Could not find your teacher profile.');

      final teacherData = teacherQuery.docs.first.data();
      final className = teacherData['classTeacherClass'] as String?;
      final section = teacherData['classTeacherSection'] as String?;

      if (className == null || section == null) {
        throw Exception('Your profile is not set up as a class teacher.');
      }

      final studentsSnapshot = await FirebaseFirestore.instance
          .collection('students')
          .where('class', isEqualTo: className)
          .where('section', isEqualTo: section)
          .get();
      if (studentsSnapshot.docs.isEmpty) return [];

      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

      final List<Future<StudentPerformanceData>> performanceFutures = studentsSnapshot.docs.map((studentDoc) async {
        // Correctly cast the data to a Map before accessing its properties.
        final studentData = studentDoc.data() as Map<String, dynamic>;
        final studentId = studentDoc.id;
        final studentName = studentData['name'] as String? ?? 'Unknown Student';

        final selectedSubjects = List<String>.from(studentData['selected_subjects'] ?? []);
        final subjectConfigDoc = await FirebaseFirestore.instance.collection('subject_configurations').doc('$className-$section').get();
        
        final configData = subjectConfigDoc.data();
        final compulsorySubjects = (configData != null && configData['compulsorySubjects'] != null) 
            ? List<String>.from(configData['compulsorySubjects']) 
            : <String>[];

        final allRelevantSubjects = {...compulsorySubjects, ...selectedSubjects}.toList();

        if (allRelevantSubjects.isEmpty) {
          return StudentPerformanceData(studentId: studentId, studentName: studentName, totalTasks: 0, completedTasks: 0);
        }

        final totalTasksQuery = await FirebaseFirestore.instance
            .collection('daily_tasks')
            .where('date', isEqualTo: today)
            .where('class_name', isEqualTo: className)
            .where('section', isEqualTo: section)
            .where('subject', whereIn: allRelevantSubjects)
            .get();
        final totalTasks = totalTasksQuery.docs.length;

        final completedTasksQuery = await FirebaseFirestore.instance
            .collection('students').doc(studentId).collection('student_tasks')
            .where('date', isEqualTo: today)
            .where('isCompleted', isEqualTo: true)
            .get();
        final completedTasks = completedTasksQuery.docs.length;

        return StudentPerformanceData(
            studentId: studentId,
            studentName: studentName,
            totalTasks: totalTasks,
            completedTasks: completedTasks);
      }).toList();

      final performanceData = await Future.wait(performanceFutures);
      performanceData.sort((a, b) => a.studentName.compareTo(b.studentName));

      return performanceData;
    } catch (e, s) {
      developer.log('Error fetching class performance', error: e, stackTrace: s, name: 'myapp.performance');
      setState(() {
        _errorMessage = e.toString();
      });
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Class Performance'),
      ),
      body: _errorMessage != null
          ? Center(
              child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('Error: $_errorMessage', style: const TextStyle(color: Colors.red)),
            ))
          : FutureBuilder<List<StudentPerformanceData>>(
              future: _performanceDataFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('An error occurred: ${snapshot.error}'));
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No student performance data found.'));
                }

                final performanceList = snapshot.data!;

                return ListView.builder(
                  itemCount: performanceList.length,
                  itemBuilder: (context, index) {
                    final performance = performanceList[index];
                    final rate = performance.completionRate;

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              performance.studentName,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Today\'s Completion', style: Theme.of(context).textTheme.bodyMedium),
                                Text(
                                  '${(rate * 100).toStringAsFixed(0)}% (${performance.completedTasks}/${performance.totalTasks})',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: rate,
                              backgroundColor: Colors.grey[300],
                              color: rate < 0.5 ? Colors.red : (rate < 0.8 ? Colors.orange : Colors.green),
                              minHeight: 10,
                            ),
                            const SizedBox(height: 16),
                            Align(
                              alignment: Alignment.centerRight,
                              child: ElevatedButton(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Full report coming soon!')),
                                  );
                                },
                                child: const Text('View Full Report'),
                              ),
                            )
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
