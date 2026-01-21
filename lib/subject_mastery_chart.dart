import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:developer' as developer;

class SubjectMasteryChart extends StatefulWidget {
  final String studentId;

  const SubjectMasteryChart({super.key, required this.studentId});

  @override
  State<SubjectMasteryChart> createState() => _SubjectMasteryChartState();
}

class _SubjectMasteryChartState extends State<SubjectMasteryChart> {
  bool _isLoading = true;
  List<String> _subjects = [];
  final List<double> _masteryData = [];

  @override
  void initState() {
    super.initState();
    _fetchMasteryData();
  }

  Future<void> _fetchMasteryData() async {
    try {
      String? studentIdField;
      String? studentClass;
      String? studentSection;

      final studentDoc = await FirebaseFirestore.instance.collection('students').doc(widget.studentId).get();
      if(studentDoc.exists && studentDoc.data() != null) {
          final studentData = studentDoc.data()!;
          studentIdField = studentData['studentId'];
          studentClass = studentData['class'];
          studentSection = studentData['section'];
          _subjects = List<String>.from(studentData['subjects'] ?? []);
      } else {
           developer.log('Student document not found for doc ID: ${widget.studentId}', name: 'myapp.mastery_chart');
           if (mounted) setState(() => _isLoading = false);
           return;
      }

      if (studentClass == null || studentSection == null || _subjects.isEmpty) {
          developer.log('Student class, section, or subjects not found', name: 'myapp.mastery_chart');
           if (mounted) setState(() => _isLoading = false);
          return;
      }

      if (studentIdField == null) {
          developer.log('Student `studentId` field not found', name: 'myapp.mastery_chart');
          if (mounted) setState(() => _isLoading = false);
          return;
      }
      
      final submissionsSnapshot = await FirebaseFirestore.instance
          .collection('student_quiz_submissions')
          .where('studentId', isEqualTo: studentIdField)
          .get();

      final Set<String> watchedLectureIds = {};
      for (var submission in submissionsSnapshot.docs) {
        final data = submission.data();
        final score = data['score'] as int?;
        final lectureId = data['lectureId'] as String?;
        if (score != null && score >= 1 && lectureId != null) {
          watchedLectureIds.add(lectureId);
        }
      }

      for (String subject in _subjects) {
          final lecturesSnapshot = await FirebaseFirestore.instance
              .collection('lectures')
              .where('class', isEqualTo: studentClass)
              .where('section', isEqualTo: studentSection)
              .where('subject', isEqualTo: subject)
              .get();

          final totalLecturesInSubject = lecturesSnapshot.docs.length;
          if (totalLecturesInSubject == 0) {
              _masteryData.add(0.0);
              continue;
          }

          int watchedLecturesInSubject = 0;
          for (var lectureDoc in lecturesSnapshot.docs) {
              if (watchedLectureIds.contains(lectureDoc.id)) {
                  watchedLecturesInSubject++;
              }
          }
          _masteryData.add(watchedLecturesInSubject / totalLecturesInSubject);
      }

    } catch (e, s) {
      developer.log('Error fetching mastery data', name: 'myapp.mastery_chart', error: e, stackTrace: s);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Card(child: ListTile(title: Text('Loading Subject Mastery...')));
    }
    if (_subjects.isEmpty || _masteryData.isEmpty) {
        return const Card(
            child: ListTile(
                title: Text('Subject Mastery Not Available'),
                subtitle: Text('No subjects or data found to display the chart.'),
            ),
        );
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
             const Text(
              'Subject Mastery',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
            ),
            const SizedBox(height: 24),
            AspectRatio(
              aspectRatio: 1.4,
              child: RadarChart(
                RadarChartData(
                  dataSets: [
                    RadarDataSet(
                      dataEntries: _masteryData.map((value) => RadarEntry(value: value * 100)).toList(),
                      borderColor: Colors.green,
                      fillColor: Colors.green.withOpacity(0.4),
                      borderWidth: 2,
                      entryRadius: 4,
                    ),
                  ],
                  radarShape: RadarShape.polygon,
                  radarBackgroundColor: Colors.grey[200]!,
                  gridBorderData: const BorderSide(color: Colors.grey, width: 1),
                  tickCount: 5, // Represents 0, 25, 50, 75, 100%
                  ticksTextStyle: const TextStyle(color: Colors.transparent, fontSize: 10),
                  tickBorderData: const BorderSide(color: Colors.grey, width: 1),
                  getTitle: (index, angle) {
                      return RadarChartTitle(
                          text: _subjects[index],
                          angle: angle,
                          positionPercentageOffset: 0.1, 
                      );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
