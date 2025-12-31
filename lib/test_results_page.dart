import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:myapp/test_result_details_page.dart';

enum _PageStatus { loading, ready, error }

class TestResultsPage extends StatefulWidget {
  const TestResultsPage({super.key});

  @override
  State<TestResultsPage> createState() => _TestResultsPageState();
}

class _TestResultsPageState extends State<TestResultsPage> {
  String? _class;
  _PageStatus _status = _PageStatus.loading;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchClassTeacherData();
  }

  Future<void> _fetchClassTeacherData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userEmail = prefs.getString('userEmail');

      if (userEmail == null) {
        if (mounted) {
          setState(() {
            _status = _PageStatus.error;
            _errorMessage = 'Could not determine logged-in user.';
          });
        }
        return;
      }

      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('email', isEqualTo: userEmail)
          .where('isClassTeacher', isEqualTo: true)
          .limit(1)
          .get();

      if (teacherQuery.docs.isNotEmpty) {
        final teacherData = teacherQuery.docs.first.data();
        // Correctly read the 'classTeacherClass' field
        final className = teacherData['classTeacherClass'] as String?;
        
        if (mounted) {
          if (className != null && className.isNotEmpty) {
            setState(() {
              _class = className;
              _status = _PageStatus.ready;
            });
          } else {
             setState(() {
              _status = _PageStatus.error;
              _errorMessage = 'Class not assigned for this teacher in the database.';
            });
          }
        }
      } else {
        if (mounted) {
          setState(() {
            _status = _PageStatus.error;
            _errorMessage = 'You are not registered as a class teacher.';
          });
        }
      }
    } catch (e) {
       if (mounted) {
          setState(() {
            _status = _PageStatus.error;
            _errorMessage = 'An error occurred while fetching data: $e';
          });
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Results'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_status) {
      case _PageStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case _PageStatus.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red, fontSize: 16),
            ),
          ),
        );
      case _PageStatus.ready:
        return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('tests')
                // Use the fetched class name for the query
                .where('class', isEqualTo: _class)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(child: Text('No tests found for class: $_class'));
              }

              final tests = snapshot.data!.docs;

              return ListView.builder(
                itemCount: tests.length,
                itemBuilder: (context, index) {
                  final test = tests[index];
                  final testData = test.data() as Map<String, dynamic>;

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                    child: ListTile(
                      title: Text(testData['title'] ?? 'No Title'),
                      subtitle: Text('Subject: ${testData['subject'] ?? 'N/A'}'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TestResultDetailsPage(
                              testId: test.id,
                              className: _class!,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          );
    }
  }
}
