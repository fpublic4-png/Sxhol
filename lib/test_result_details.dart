import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';

class TestResultDetailsPage extends StatelessWidget {
  final String testId;
  final String className;

  const TestResultDetailsPage({
    super.key,
    required this.testId,
    required this.className,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Test Result Details')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _getTestResults(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No results found for this test.'));
          }

          final results = snapshot.data!;

          return ListView.builder(
            itemCount: results.length,
            itemBuilder: (context, index) {
              final result = results[index];
              final studentName = result['studentName'] ?? 'N/A';
              final score = result['score'];
              final fatherPhone = result['fatherPhone'];

              return Card(
                margin: const EdgeInsets.symmetric(
                  vertical: 8.0,
                  horizontal: 16.0,
                ),
                child: ListTile(
                  title: Text(studentName),
                  subtitle: score != null
                      ? Text('Score: $score')
                      : Row(
                          children: [
                            const Text('Not Attempted'),
                            const SizedBox(width: 10),
                            Text('Father\'s Phone: $fatherPhone'),
                            IconButton(
                              icon: const Icon(Icons.copy),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: fatherPhone),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Phone number copied to clipboard',
                                    ),
                                  ),
                                );
                              },
                            ),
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

  Future<List<Map<String, dynamic>>> _getTestResults() async {
    final testDoc = await FirebaseFirestore.instance
        .collection('tests')
        .doc(testId)
        .get();
    final testSubmissions =
        testDoc.data()?['submissions'] as Map<String, dynamic>? ?? {};

    final studentsQuery = await FirebaseFirestore.instance
        .collection('students')
        .where('class', isEqualTo: className)
        .get();

    final studentResults = <Map<String, dynamic>>[];

    for (final studentDoc in studentsQuery.docs) {
      final studentData = studentDoc.data();
      final studentId = studentDoc.id;

      if (testSubmissions.containsKey(studentId)) {
        studentResults.add({
          'studentName': studentData['name'],
          'score': testSubmissions[studentId]['score'],
        });
      } else {
        studentResults.add({
          'studentName': studentData['name'],
          'score': null,
          'fatherPhone': studentData['fatherPhone'],
        });
      }
    }

    studentResults.sort((a, b) {
      if (a['score'] == null && b['score'] == null) return 0;
      if (a['score'] == null) return 1;
      if (b['score'] == null) return -1;
      return (b['score'] as num).compareTo(a['score'] as num);
    });

    return studentResults;
  }
}
