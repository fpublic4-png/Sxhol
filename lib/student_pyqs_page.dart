import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:developer' as developer;

class StudentPyqsPage extends StatefulWidget {
  const StudentPyqsPage({super.key});

  @override
  _StudentPyqsPageState createState() => _StudentPyqsPageState();
}

class _StudentPyqsPageState extends State<StudentPyqsPage> {
  String? _selectedYear;
  String? _selectedSubject;
  String? _studentClass;
  String? _studentSection;

  bool _isLoading = true;
  bool _searchPerformed = false;

  List<String> _years = [];
  List<String> _subjects = [];
  List<DocumentSnapshot> _pyqs = [];

  @override
  void initState() {
    super.initState();
    _generateYears();
    _loadStudentData();
  }

  void _generateYears() {
    final currentYear = DateTime.now().year;
    _years = List.generate(10, (index) => (currentYear - index - 1).toString());
  }

  Future<void> _loadStudentData() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      if (userId == null) {
        throw Exception("User not logged in. Please restart the app.");
      }

      final studentQuery = await FirebaseFirestore.instance
          .collection('students')
          .where('studentId', isEqualTo: userId)
          .limit(1)
          .get();

      if (studentQuery.docs.isNotEmpty) {
        final studentData = studentQuery.docs.first.data();
        if (mounted) {
          setState(() {
            _studentClass = studentData['class'];
            _studentSection = studentData['section'];
            if (studentData.containsKey('selected_subjects')) {
              _subjects = List<String>.from(studentData['selected_subjects']);
            }
            _isLoading = false;
          });
        }
      } else {
        throw Exception("Could not find student data.");
      }
    } catch (e, s) {
      developer.log(
        'Error loading student data for PYQs',
        name: 'myapp.pyqs',
        error: e,
        stackTrace: s,
      );
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _findPapers() async {
    if (_studentClass == null || _studentSection == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not verify student class or section. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (_selectedYear == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a year before searching.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _searchPerformed = true;
    });

    try {
      Query query = FirebaseFirestore.instance
          .collection('pyqs')
          .where('class', isEqualTo: _studentClass)
          .where('section', isEqualTo: _studentSection)
          .where('year', isEqualTo: _selectedYear);

      if (_selectedSubject != null && _selectedSubject != 'All Subjects') {
        query = query.where('subject', isEqualTo: _selectedSubject);
      }

      final results = await query.get();
      if (mounted) {
        setState(() {
          _pyqs = results.docs;
          _isLoading = false;
        });
      }
    } catch (e, s) {
      developer.log(
        'Error finding papers',
        name: 'myapp.pyqs',
        error: e,
        stackTrace: s,
      );
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('An error occurred while searching: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Previous Year Questions (PYQs)',
          style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        automaticallyImplyLeading: false, // This will remove the back button
      ),
      body: (_isLoading && !_searchPerformed)
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFilterCard(),
                  const SizedBox(height: 24),
                  if (_isLoading && _searchPerformed)
                    const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                      ),
                    )
                  else
                    _buildResults(),
                ],
              ),
            ),
    );
  }

  Widget _buildFilterCard() {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withAlpha((255 * 0.1).round()),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PYQ Library',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
          ),
          const SizedBox(height: 8),
          const Text(
            'Filter and find question papers from previous years.',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 24),
          _buildDropdown(
            label: 'Year',
            value: _selectedYear,
            items: _years,
            hint: 'Select Year',
            onChanged: (value) => setState(() => _selectedYear = value),
          ),
          const SizedBox(height: 16),
          _buildDropdown(
            label: 'Subject',
            value: _selectedSubject,
            items: ['All Subjects', ..._subjects],
            hint: 'All Subjects',
            onChanged: (value) => setState(() => _selectedSubject = value),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _findPapers,
              icon: const Icon(Icons.search, size: 18),
              label: const Text('Find Paper'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    String? value,
    required List<String> items,
    required String hint,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF7F8F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
          ),
          hint: Text(hint),
          items: items
              .toSet()
              .toList()
              .map((i) => DropdownMenuItem(value: i, child: Text(i)))
              .toList(),
          onChanged: onChanged,
          isExpanded: true,
        ),
      ],
    );
  }

  Widget _buildResults() {
    if (!_searchPerformed) {
      return const SizedBox.shrink();
    }

    if (_pyqs.isEmpty) {
      return Center(
        child: Column(
          children: const [
            SizedBox(height: 40),
            Icon(Icons.folder_off_outlined, size: 60, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No Papers Found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'There are no PYQs available for your class with the selected filters.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _pyqs.length,
      itemBuilder: (context, index) {
        final doc = _pyqs[index];
        final data = doc.data() as Map<String, dynamic>;
        final link = data['googleDriveLink'] as String? ?? '';

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 12,
            ),
            title: Text(
              data['subject'] ?? 'N/A',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('Year: ${data['year']}'),
            trailing: const Icon(Icons.open_in_new, color: Colors.blue),
            onTap: () async {
              if (link.isNotEmpty) {
                final uri = Uri.parse(link);
                try {
                  if (!await launchUrl(uri)) {
                    throw 'Could not launch $link';
                  }
                } catch (e, s) {
                  developer.log('Could not launch $link', name: 'myapp.pyqs', error: e, stackTrace: s);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not open the link.'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No link available for this paper.'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            },
          ),
        );
      },
    );
  }
}
