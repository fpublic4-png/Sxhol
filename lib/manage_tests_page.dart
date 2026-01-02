import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'create_test_page.dart';

class ManageTestsPage extends StatefulWidget {
  const ManageTestsPage({super.key});

  @override
  _ManageTestsPageState createState() => _ManageTestsPageState();
}

class _ManageTestsPageState extends State<ManageTestsPage> {
  String? _teacherId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTeacherId();
  }

  Future<void> _loadTeacherId() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail');
    if (userEmail == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (mounted) {
        if (teacherQuery.docs.isNotEmpty) {
          setState(() {
            _teacherId = teacherQuery.docs.first.id;
            _isLoading = false;
          });
        } else {
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteTest(String testId) async {
    try {
      await FirebaseFirestore.instance.collection('tests').doc(testId).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test deleted successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting test: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _navigateToCreateTestPage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CreateTestPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FAF6),
      appBar: AppBar(
        title: const Text(
          'Manage Tests',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: ElevatedButton.icon(
              onPressed: _navigateToCreateTestPage,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Create New Test'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _teacherId == null
          ? const Center(child: Text('Could not find teacher information.'))
          : _buildTestHistoryCard(),
    );
  }

  Widget _buildTestHistoryCard() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Card(
        elevation: 2,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Test History',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'A list of tests you have created.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              _buildHeaderRow(),
              const Divider(),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('tests')
                      .where('teacherId', isEqualTo: _teacherId)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return const Center(child: Text('Something went wrong.'));
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 40.0),
                          child: Text(
                            'You have not created any tests yet.',
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        ),
                      );
                    }

                    final tests = snapshot.data!.docs;

                    // Sort manually to avoid Firestore query issues
                    tests.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      final aTimestamp = aData['createdAt'] as Timestamp?;
                      final bTimestamp = bData['createdAt'] as Timestamp?;
                      if (aTimestamp == null && bTimestamp == null) return 0;
                      if (aTimestamp == null) return 1;
                      if (bTimestamp == null) return -1;
                      return bTimestamp.compareTo(aTimestamp); // descending
                    });

                    return ListView.separated(
                      itemCount: tests.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final doc = tests[index];
                        final test = doc.data() as Map<String, dynamic>? ?? {};
                        return _buildTestRow(doc.id, test);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow() {
    const headerStyle = TextStyle(
      fontWeight: FontWeight.w600,
      color: Colors.black54,
    );
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text('Title', style: headerStyle)),
          Expanded(flex: 2, child: Text('Class', style: headerStyle)),
          Expanded(flex: 3, child: Text('Subject', style: headerStyle)),
          Expanded(flex: 2, child: Text('Date', style: headerStyle)),
          Expanded(
            flex: 2,
            child: Text(
              'Questions',
              style: headerStyle,
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'Actions',
              style: headerStyle,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestRow(String docId, Map<String, dynamic> test) {
    final questionCount = (test['questions'] as List?)?.length ?? 0;

    String formattedDate = 'N/A';
    if (test['date'] != null) {
      try {
        // Assuming date is stored as a String 'YYYY-MM-DD'
        final date = DateTime.parse(test['date']);
        formattedDate = DateFormat('MMM d, yyyy').format(date);
      } catch (e) {
        // If parsing fails, use the original string
        formattedDate = test['date'].toString();
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(test['title'] ?? 'N/A')),
          Expanded(
            flex: 2,
            child: Text("${test['class'] ?? ''}-${test['section'] ?? ''}"),
          ),
          Expanded(flex: 3, child: Text(test['subject'] ?? 'N/A')),
          Expanded(flex: 2, child: Text(formattedDate)),
          Expanded(
            flex: 2,
            child: Center(child: Text(questionCount.toString())),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                tooltip: 'Delete Test',
                onPressed: () => _showDeleteConfirmation(docId),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(String testId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Test'),
          content: const Text(
            'Are you sure you want to delete this test? This action cannot be undone.',
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
              onPressed: () {
                Navigator.of(context).pop();
                _deleteTest(testId);
              },
            ),
          ],
        );
      },
    );
  }
}
