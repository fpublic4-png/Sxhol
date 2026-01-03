import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;

class LecturesReportCard extends StatefulWidget {
  final String studentId;
  const LecturesReportCard({super.key, required this.studentId});

  @override
  LecturesReportCardState createState() => LecturesReportCardState();
}

class LecturesReportCardState extends State<LecturesReportCard> {
  int _totalLectures = 0;
  int _watchedLectures = 0;

  @override
  void initState() {
    super.initState();
    _fetchLecturesData();
  }

  Future<void> _fetchLecturesData() async {
    developer.log(
      'Fetching lectures data for student document ID: ${widget.studentId}',
      name: 'myapp.lectures_card',
    );
    if (widget.studentId.isNotEmpty) {
      try {
        // 0. Get the application-specific student ID from the students collection
        final studentDoc = await FirebaseFirestore.instance
            .collection('students')
            .doc(widget.studentId)
            .get();
        if (!studentDoc.exists) {
          developer.log(
            'Student document with ID ${widget.studentId} not found.',
            name: 'myapp.lectures_card',
            level: 900,
          );
          return;
        }
        final appSpecificStudentId = studentDoc.data()?['studentId'];
        if (appSpecificStudentId == null) {
          developer.log(
            'Application-specific studentId not found in document ${widget.studentId}.',
            name: 'myapp.lectures_card',
            level: 900,
          );
          return;
        }
        developer.log(
          'Found app-specific student ID: $appSpecificStudentId',
          name: 'myapp.lectures_card',
        );

        // 1. Fetch all lectures to get the total count
        final lecturesQuery = await FirebaseFirestore.instance
            .collectionGroup('lectures')
            .get();
        final totalLectures = lecturesQuery.docs.length;
        developer.log(
          'Found $totalLectures total lectures.',
          name: 'myapp.lectures_card',
        );

        // 2. Fetch quiz results for the student
        final quizResultsQuery = await FirebaseFirestore.instance
            .collection('student_quiz_submissions') // Corrected collection name
            .where(
              'studentId',
              isEqualTo: appSpecificStudentId,
            ) // Use the correct ID
            .get();

        developer.log(
          'Found ${quizResultsQuery.docs.length} quiz results for student.',
          name: 'myapp.lectures_card',
        );

        // 3. Count "watched" lectures (score >= 1)
        final watchedLectureIds = <String>{};
        for (var doc in quizResultsQuery.docs) {
          final data = doc.data();
          final score = data['score'] as int?;
          final lectureId = data['lectureId'] as String?;

          if (score != null && lectureId != null && score >= 1) {
            watchedLectureIds.add(lectureId);
          }
        }

        final watchedLectures = watchedLectureIds.length;
        developer.log(
          '$watchedLectures lectures are considered "watched".',
          name: 'myapp.lectures_card',
        );

        if (mounted) {
          setState(() {
            _totalLectures = totalLectures;
            _watchedLectures = watchedLectures;
          });
        }
      } catch (e, s) {
        developer.log(
          'Error fetching lectures data',
          name: 'myapp.lectures_card',
          error: e,
          stackTrace: s,
        );
      }
    } else {
      developer.log(
        'StudentId is empty, not fetching lectures data',
        name: 'myapp.lectures_card',
        level: 900,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double percentageWatched = _totalLectures > 0
        ? (_watchedLectures / _totalLectures) * 100
        : 0.0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
        side: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Lectures Progress',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildStatCard(
                  'Total Lectures',
                  _totalLectures.toString(),
                  Colors.grey.shade400,
                  Colors.black,
                ),
                const SizedBox(width: 16),
                _buildStatCard(
                  'Watched',
                  '${percentageWatched.toStringAsFixed(0)}%',
                  Colors.purple,
                  Colors.purple,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    Color borderColor,
    Color valueColor,
  ) {
    return Expanded(
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.0),
          side: BorderSide(color: borderColor, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  color: valueColor,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(title, style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
      ),
    );
  }
}
