import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;

class LectureProgressCard extends StatefulWidget {
  final String studentId;

  const LectureProgressCard({super.key, required this.studentId});

  @override
  State<LectureProgressCard> createState() => _LectureProgressCardState();
}

class _LectureProgressCardState extends State<LectureProgressCard> {
  bool _isLoading = true;
  int _totalLectures = 0;
  int _watchedLectures = 0;
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    _fetchLectureProgress();
  }

  Future<void> _fetchLectureProgress() async {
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
      } else {
           developer.log('Student document not found for doc ID: ${widget.studentId}', name: 'myapp.lecture_progress');
           if (mounted) setState(() => _isLoading = false);
           return;
      }

      if (studentClass == null || studentSection == null) {
          developer.log('Student class or section not found', name: 'myapp.lecture_progress');
           if (mounted) setState(() => _isLoading = false);
          return;
      }

      final lecturesSnapshot = await FirebaseFirestore.instance
          .collection('lectures')
          .where('class', isEqualTo: studentClass)
          .where('section', isEqualTo: studentSection)
          .get();

      _totalLectures = lecturesSnapshot.docs.length;

      if (studentIdField == null) {
          developer.log('Student `studentId` field not found', name: 'myapp.lecture_progress');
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
      _watchedLectures = watchedLectureIds.length;

      if (_totalLectures > 0) {
        _progress = _watchedLectures / _totalLectures;
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e, s) {
      developer.log('Error fetching lecture progress', name: 'myapp.lecture_progress', error: e, stackTrace: s);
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
      return const Card(
        child: ListTile(
          title: Text('Loading Lecture Progress...'),
          subtitle: LinearProgressIndicator(),
        ),
      );
    }
    
    if (_totalLectures == 0) {
        return const Card(
            child: ListTile(
                title: Text('No Lectures Available'),
                subtitle: Text('No lectures have been assigned to your class yet.'),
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
              'Lecture Progress',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Watched: $_watchedLectures',
                  style: const TextStyle(fontSize: 16),
                ),
                Text(
                  'Total: $_totalLectures',
                  style: const TextStyle(fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: _progress,
              backgroundColor: Colors.grey[200],
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
              minHeight: 10,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${(_progress * 100).toStringAsFixed(0)}% complete',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
