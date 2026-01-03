import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;

class LectureResponseCard extends StatefulWidget {
  const LectureResponseCard({super.key});

  @override
  _LectureResponseCardState createState() => _LectureResponseCardState();
}

class _LectureResponseCardState extends State<LectureResponseCard> {
  Map<String, List<Map<String, dynamic>>> _lectureSubmissions = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchLectureResponses();
  }

  Future<void> _fetchLectureResponses() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userEmail = prefs.getString('userEmail');
      if (userEmail == null) {
        developer.log(
          'Teacher email not found',
          name: 'myapp.lecture_response',
        );
        setState(() => _isLoading = false);
        return;
      }

      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('email', isEqualTo: userEmail)
          .limit(1)
          .get();
      if (teacherQuery.docs.isEmpty) {
        developer.log('Teacher not found', name: 'myapp.lecture_response');
        setState(() => _isLoading = false);
        return;
      }

      final teacherDoc = teacherQuery.docs.first;
      final teacherData = teacherDoc.data();

      if (teacherData['isClassTeacher'] != true) {
        developer.log('Not a class teacher', name: 'myapp.lecture_response');
        setState(() => _isLoading = false);
        return;
      }

      final assignedClass = teacherData['classTeacherClass'];
      final assignedSection = teacherData['classTeacherSection'];

      if (assignedClass == null || assignedSection == null) {
        developer.log(
          'Class or section not assigned',
          name: 'myapp.lecture_response',
        );
        setState(() => _isLoading = false);
        return;
      }

      final lecturesSnapshot = await FirebaseFirestore.instance
          .collection('lectures')
          .where('class', isEqualTo: assignedClass)
          .get();

      if (lecturesSnapshot.docs.isEmpty) {
        developer.log(
          'No lectures found for class: $assignedClass',
          name: 'myapp.lecture_response',
        );
        setState(() {
          _isLoading = false;
          _lectureSubmissions = {};
        });
        return;
      }

      final studentsSnapshot = await FirebaseFirestore.instance
          .collection('students')
          .where('class', isEqualTo: assignedClass)
          .where('section', isEqualTo: assignedSection)
          .get();

      final studentIdsForQuery = studentsSnapshot.docs
          .map((doc) => doc.data()['studentId'])
          .toList();

      if (studentIdsForQuery.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      final submissionsSnapshot = await FirebaseFirestore.instance
          .collection('student_quiz_submissions')
          .where('studentId', whereIn: studentIdsForQuery)
          .get();

      final submissionsMap = <String, int>{};
      for (var subDoc in submissionsSnapshot.docs) {
        final subData = subDoc.data();
        final studentId = subData['studentId'];
        final lectureId = subData['lectureId'];
        final score = subData['score'] as int?;
        if (studentId != null && lectureId != null && score != null) {
          submissionsMap['$studentId-$lectureId'] = score;
        }
      }

      Map<String, List<Map<String, dynamic>>> lectureSubmissions = {};

      for (var lectureDoc in lecturesSnapshot.docs) {
        final lectureId = lectureDoc.id;
        final lectureTitle = lectureDoc.data()['title'] ?? 'Untitled';
        List<Map<String, dynamic>> studentResults = [];

        for (var studentDoc in studentsSnapshot.docs) {
          final studentData = studentDoc.data();
          final studentId = studentData['studentId'];
          final studentName = studentData['name'] ?? 'N/A';
          // Corrected field name from 'fatherMobile' to 'fatherPhone'
          final fatherNumber = studentData['fatherPhone'];

          final lookupKey = '$studentId-$lectureId';
          final score = submissionsMap[lookupKey];

          studentResults.add({
            'studentName': studentName,
            'score': score,
            'fatherNumber': fatherNumber,
          });
        }
        lectureSubmissions[lectureTitle] = studentResults;
      }

      if (mounted) {
        setState(() {
          _lectureSubmissions = lectureSubmissions;
          _isLoading = false;
        });
      }
    } catch (e, s) {
      developer.log(
        'Error fetching lecture responses',
        name: 'myapp.lecture_response',
        error: e,
        stackTrace: s,
      );
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Lectures Response',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_lectureSubmissions.isEmpty)
              const Center(
                child: Text(
                  'No lectures or student data found for your class.',
                ),
              )
            else
              ..._lectureSubmissions.entries.map((entry) {
                return ExpansionTile(
                  title: Text(
                    entry.key,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  children: entry.value.map((result) {
                    final score = result['score'];
                    final fatherNumber = result['fatherNumber'];

                    Widget trailingWidget;
                    if ((score == null || score == 0)) {
                      if (fatherNumber != null && fatherNumber.isNotEmpty) {
                        trailingWidget = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(fatherNumber),
                            IconButton(
                              icon: const Icon(Icons.copy, size: 16),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: fatherNumber),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Copied to clipboard'),
                                  ),
                                );
                              },
                            ),
                          ],
                        );
                      } else {
                        trailingWidget = Text(
                          score == null ? 'No Submission' : 'Score: 0',
                          style: TextStyle(
                            fontStyle: FontStyle.italic,
                            color: Colors.grey[600],
                          ),
                        );
                      }
                    } else {
                      trailingWidget = Text(
                        'Score: $score',
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    }

                    return ListTile(
                      title: Text(result['studentName']!),
                      trailing: trailingWidget,
                    );
                  }).toList(),
                );
              }),
          ],
        ),
      ),
    );
  }
}
