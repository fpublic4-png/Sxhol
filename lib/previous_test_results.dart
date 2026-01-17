import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;

class PreviousTestResults extends StatefulWidget {
  final String studentId;

  const PreviousTestResults({super.key, required this.studentId});

  @override
  State<PreviousTestResults> createState() => _PreviousTestResultsState();
}

class _PreviousTestResultsState extends State<PreviousTestResults> {
  bool _isLoading = true;
  final List<Map<String, dynamic>> _testResults = [];

  @override
  void initState() {
    super.initState();
    _fetchTestResults();
  }

  Future<void> _fetchTestResults() async {
    try {
      String? studentIdField;
      final studentDoc = await FirebaseFirestore.instance.collection('students').doc(widget.studentId).get();
      if(studentDoc.exists && studentDoc.data() != null) {
          studentIdField = studentDoc.data()!['studentId'];
      } else {
          developer.log('Student document not found for doc ID: ${widget.studentId}', name: 'myapp.test_results');
          if (mounted) setState(() => _isLoading = false);
          return;
      }

      if (studentIdField == null) {
          developer.log('Student `studentId` field not found', name: 'myapp.test_results');
          if (mounted) setState(() => _isLoading = false);
          return;
      }

      final submissionsSnapshot = await FirebaseFirestore.instance
          .collection('student_quiz_submissions')
          .where('studentId', isEqualTo: studentIdField)
          .get();

      if (submissionsSnapshot.docs.isEmpty) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      for (var submissionDoc in submissionsSnapshot.docs) {
        final submissionData = submissionDoc.data();
        final testId = submissionData['testId'];
        final score = submissionData['score'];

        if (testId != null) {
          final testDoc = await FirebaseFirestore.instance.collection('tests').doc(testId).get();
          if (testDoc.exists) {
            final testData = testDoc.data()!;
            _testResults.add({
              'title': testData['title'] ?? 'Untitled Test',
              'score': score,
              'totalMarks': testData['totalMarks'] ?? 0,
            });
          }
        }
      }
    } catch (e, s) {
      developer.log('Error fetching test results', name: 'myapp.test_results', error: e, stackTrace: s);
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
    return const Card(child: ListTile(title: Text('Loading Test Results...')));
  }

  if (_testResults.isEmpty) {
    return const Card(
      child: ListTile(
        leading: Icon(Icons.history_edu, color: Colors.grey),
        title: Text('No Test Results Found'),
        subtitle: Text('Your past test scores will appear here.'),
      ),
    );
  }

  return Card(
    elevation: 4,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: ExpansionTile(
      leading: const Icon(Icons.history, color: Colors.green),
      title: const Text(
        'View Previous Test Results',
        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
      ),
      children: _testResults.map((result) {
        final int score = result['score'] ?? 0;
        final int totalMarks = result['totalMarks'] ?? 0;
        final double percentage = totalMarks > 0 ? (score / totalMarks) * 100 : 0;

        return ListTile(
          title: Text(result['title'], style: const TextStyle(fontWeight: FontWeight.w500)),
          trailing: Text(
            '$score / $totalMarks (${percentage.toStringAsFixed(1)}%)',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
          ),
        );
      }).toList(),
    ),
  );
}
}
