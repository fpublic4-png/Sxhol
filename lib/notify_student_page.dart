import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotifyStudentPage extends StatefulWidget {
  const NotifyStudentPage({super.key});

  @override
  _NotifyStudentPageState createState() => _NotifyStudentPageState();
}

class _NotifyStudentPageState extends State<NotifyStudentPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  String? _selectedClassSection;
  String? _teacherId;
  String? _schoolId;

  List<String> _classSections = [];
  bool _isLoading = true;
  Stream<QuerySnapshot>? _notificationStream;

  @override
  void initState() {
    super.initState();
    _loadTeacherData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadTeacherData() async {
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

      if (teacherQuery.docs.isNotEmpty) {
        final teacherDoc = teacherQuery.docs.first;
        final teacherData = teacherDoc.data();
        _teacherId = teacherDoc.id;
        _schoolId = teacherData['schoolId'];

        final List<String> classSections = [];
        if (teacherData['classes_taught'] is Map) {
          (teacherData['classes_taught'] as Map).forEach((className, sections) {
            if (sections is List) {
              for (var section in sections) {
                classSections.add('$className-$section');
              }
            }
          });
        }

        if (mounted) {
          setState(() {
            _classSections = classSections;
            _notificationStream = FirebaseFirestore.instance
                .collection('notifications')
                .snapshots();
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
          SnackBar(
            content: Text('Error loading data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _sendNotification() async {
    if (_formKey.currentState?.validate() ?? false) {
      if (_selectedClassSection == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a class.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      final parts = _selectedClassSection!.split('-');
      final className = parts[0];
      final section = parts.length > 1 ? parts[1] : '';

      try {
        await FirebaseFirestore.instance.collection('notifications').add({
          'title': _titleController.text.trim(),
          'message': _messageController.text.trim(),
          'class': className,
          'section': section,
          'teacherId': _teacherId,
          'schoolId': _schoolId, // Add school ID to the notification
          'createdAt': Timestamp.now(),
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        _formKey.currentState?.reset();
        _titleController.clear();
        _messageController.clear();
        if (mounted) {
          setState(() {
            _selectedClassSection = null;
          });
        }
        FocusScope.of(context).unfocus();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send notification: $e'),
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
        title: const Text('Notify Student'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _selectedClassSection,
                      items: _classSections.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          _selectedClassSection = newValue;
                        });
                      },
                      decoration: const InputDecoration(
                        labelText: 'Class',
                      ),
                      validator: (value) => value == null ? 'Please select a class' : null,
                    ),
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a title';
                        }
                        return null;
                      },
                    ),
                    TextFormField(
                      controller: _messageController,
                      decoration: const InputDecoration(labelText: 'Message'),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a message';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _sendNotification,
                      child: const Text('Send Notification'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
