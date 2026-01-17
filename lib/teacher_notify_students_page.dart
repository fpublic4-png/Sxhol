
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TeacherNotifyStudentsPage extends StatefulWidget {
  const TeacherNotifyStudentsPage({super.key});

  @override
  State<TeacherNotifyStudentsPage> createState() => _TeacherNotifyStudentsPageState();
}

class _TeacherNotifyStudentsPageState extends State<TeacherNotifyStudentsPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  
  String? _selectedClass;
  String? _selectedSection;
  bool _isLoading = true;
  String? _teacherEmail;

  List<String> _teacherClasses = [];
  List<String> _teacherSections = [];

  @override
  void initState() {
    super.initState();
    _fetchTeacherData();
  }

  Future<void> _fetchTeacherData() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail');

    if (userEmail == null) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not identify teacher. Please log in again.')),
        );
      }
      return;
    }

    setState(() {
      _teacherEmail = userEmail;
    });

    try {
      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (teacherQuery.docs.isNotEmpty) {
        final teacherData = teacherQuery.docs.first.data();
        
        final Set<String> classes = {};
        final Set<String> sections = {};

        if (teacherData.containsKey('classes_taught') && teacherData['classes_taught'] is Map) {
          (teacherData['classes_taught'] as Map).forEach((className, sectionList) {
            classes.add(className.toString());
            if (sectionList is List) {
              for (var section in sectionList) {
                sections.add(section.toString());
              }
            }
          });
        }

        if (mounted) {
          setState(() {
            _teacherClasses = classes.toList()..sort();
            _teacherSections = sections.toList()..sort();
            _isLoading = false;
          });
        }
      } else {
         if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching teacher data: $e')),
        );
      }
    }
  }

  Future<void> _sendNotification() async {
    if (_formKey.currentState!.validate() && _teacherEmail != null) {
      setState(() => _isLoading = true);

      try {
        await FirebaseFirestore.instance.collection('notifications').add({
          'title': _titleController.text,
          'message': _messageController.text,
          'class': _selectedClass,
          'section': _selectedSection,
          'teacherEmail': _teacherEmail,
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false, 
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Notification sent successfully!')),
          );
          _formKey.currentState!.reset();
          _titleController.clear();
          _messageController.clear();
          setState(() {
            _selectedClass = null;
            _selectedSection = null;
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to send notification: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: const Text('Notify Students', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.green,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _teacherClasses.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    'You are not assigned to any classes. Please contact the admin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ),
              )
            : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Create a New Notification',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF333333)),
                        ),
                        const SizedBox(height: 24),
                        
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedClass,
                                decoration: const InputDecoration(labelText: 'Select Class', border: OutlineInputBorder()),
                                items: _teacherClasses.map((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
                                onChanged: (newValue) => setState(() => _selectedClass = newValue),
                                validator: (value) => value == null ? 'Please select a class' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedSection,
                                decoration: const InputDecoration(labelText: 'Select Section', border: OutlineInputBorder()),
                                items: _teacherSections.map((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
                                onChanged: (newValue) => setState(() => _selectedSection = newValue),
                                validator: (value) => value == null ? 'Please select a section' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(labelText: 'Title', hintText: 'e.g., Homework Reminder', border: OutlineInputBorder()),
                          validator: (value) => (value == null || value.isEmpty) ? 'Please enter a title' : null,
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _messageController,
                          decoration: const InputDecoration(labelText: 'Message', hintText: 'Enter your notification...', border: OutlineInputBorder()),
                          maxLines: 5,
                          validator: (value) => (value == null || value.isEmpty) ? 'Please enter a message' : null,
                        ),
                        const SizedBox(height: 32),

                        ElevatedButton.icon(
                          onPressed: _sendNotification,
                          icon: const Icon(Icons.send),
                          label: const Text('Send Notification'),
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: Colors.green,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
