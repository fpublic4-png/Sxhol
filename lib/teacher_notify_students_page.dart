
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
            const SnackBar(
              content: Text('Notification sent successfully!'),
              backgroundColor: Colors.green,
            ),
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
      backgroundColor: Colors.grey[50], // Softer background color
      appBar: AppBar(
        title: const Text('Notify Students', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 1,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : _teacherClasses.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.warning_amber_rounded, size: 80, color: Colors.grey[400]),
                      const SizedBox(height: 20),
                      Text(
                        'You are not assigned to any classes. Please contact the admin to get access.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 80.0), // Add padding for floating button
              child: Card(
                elevation: 8,
                shadowColor: Colors.green.withOpacity(0.2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Create a New Notification',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                        const SizedBox(height: 24),
                        
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _selectedClass,
                                decoration: _inputDecoration('Select Class', Icons.class_),
                                items: _teacherClasses.map((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
                                onChanged: (newValue) => setState(() => _selectedClass = newValue),
                                validator: (value) => value == null ? 'Please select a class' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _selectedSection,
                                decoration: _inputDecoration('Select Section', Icons.people_outline),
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
                          decoration: _inputDecoration('Title', Icons.title, hint: 'e.g., Homework Reminder'),
                          validator: (value) => (value == null || value.isEmpty) ? 'Please enter a title' : null,
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _messageController,
                          decoration: _inputDecoration('Message', Icons.message, hint: 'Enter your notification...'),
                          maxLines: 6,
                          validator: (value) => (value == null || value.isEmpty) ? 'Please enter a message' : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      floatingActionButton: _isLoading || _teacherClasses.isEmpty
        ? null
        : FloatingActionButton.extended(
            onPressed: _sendNotification,
            label: const Text('Send Notification', style: TextStyle(fontWeight: FontWeight.bold)),
            icon: const Icon(Icons.send),
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            elevation: 8,
            splashColor: Colors.green[800],
          ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.green),
      filled: true,
      fillColor: Colors.grey[100],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.green, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1),
      ),
    );
  }
}
