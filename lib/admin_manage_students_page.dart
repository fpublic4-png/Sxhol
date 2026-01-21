
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminManageStudentsPage extends StatefulWidget {
  const AdminManageStudentsPage({super.key});

  @override
  State<AdminManageStudentsPage> createState() => _AdminManageStudentsPageState();
}

class _AdminManageStudentsPageState extends State<AdminManageStudentsPage> {
  String? _schoolId;

  @override
  void initState() {
    super.initState();
    _loadSchoolId();
  }

  Future<void> _loadSchoolId() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _schoolId = prefs.getString('selectedSchoolId');
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_schoolId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Students'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('students')
            .where('schoolId', isEqualTo: _schoolId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final students = snapshot.data!.docs;

          if (students.isEmpty) {
            return const Center(
              child: Text(
                'No students found for this school.',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            itemCount: students.length,
            itemBuilder: (context, index) {
              final student = students[index];
              final data = student.data() as Map<String, dynamic>;
              final studentName = data['name'] ?? 'N/A';
              final studentId = data['studentId'] ?? 'N/A';
              final className = data['class'] ?? 'N/A';
              final section = data['section'] ?? 'N/A';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16.0),
                  title: Text(studentName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Text('ID: $studentId'),
                      Text('Class: $className, Section: $section'),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.green),
                        onPressed: () => _showAddStudentDialog(context: context, student: student, schoolId: _schoolId!),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteStudent(context, student.id),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddStudentDialog(context: context, schoolId: _schoolId!),
        icon: const Icon(Icons.add),
        label: const Text('Add Student'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _deleteStudent(BuildContext context, String docId) {
    FirebaseFirestore.instance.collection('students').doc(docId).delete();
  }

  void _showAddStudentDialog({required BuildContext context, DocumentSnapshot? student, required String schoolId}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AddStudentDialog(student: student, schoolId: schoolId);
      },
    );
  }
}

class AddStudentDialog extends StatefulWidget {
  final DocumentSnapshot? student;
  final String schoolId;

  const AddStudentDialog({super.key, this.student, required this.schoolId});

  @override
  State<AddStudentDialog> createState() => _AddStudentDialogState();
}

class _AddStudentDialogState extends State<AddStudentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _studentIdController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _fatherNameController = TextEditingController();
  final _motherNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _rollNumberController = TextEditingController();

  String? _selectedClass;
  String? _selectedSection;
  String? _selectedHouse;
  bool _isLoading = false;

  final List<String> _classes = ['Nursery', 'LKG', 'UKG', '1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12'];
  final List<String> _sections = ['A', 'B', 'C', 'D', 'E'];
  final List<String> _houses = ['Earth', 'Uranus', 'Saturn', 'Mars'];

  @override
  void initState() {
    super.initState();
    if (widget.student != null) {
      final data = widget.student!.data() as Map<String, dynamic>;
      _studentIdController.text = data['studentId'] ?? '';
      _nameController.text = data['name'] ?? '';
      _emailController.text = data['email'] ?? '';
      _fatherNameController.text = data['fatherName'] ?? '';
      _motherNameController.text = data['motherName'] ?? '';
      _phoneController.text = data['phone'] ?? '';
      _rollNumberController.text = data['rollNumber']?.toString() ?? '';
      _selectedClass = data['class'];
      _selectedSection = data['section'];
      _selectedHouse = data['house'];
    }
  }

  Future<void> _saveStudent() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        UserCredential? userCredential;

        if (widget.student == null) {
          userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
        }

        final studentData = {
          'studentId': _studentIdController.text,
          'name': _nameController.text,
          'email': _emailController.text.trim(),
          'fatherName': _fatherNameController.text,
          'motherName': _motherNameController.text,
          'phone': _phoneController.text,
          'rollNumber': int.tryParse(_rollNumberController.text) ?? 0,
          'class': _selectedClass,
          'section': _selectedSection,
          'house': _selectedHouse,
          'uid': widget.student == null ? userCredential!.user!.uid : (widget.student!.data() as Map<String, dynamic>)['uid'],
          'schoolId': widget.schoolId,
        };

        if (widget.student == null) {
          await FirebaseFirestore.instance.collection('students').doc(userCredential!.user!.uid).set(studentData);
        } else {
          await FirebaseFirestore.instance.collection('students').doc(widget.student!.id).update(studentData);
        }

        if (mounted) Navigator.of(context).pop();
      } on FirebaseAuthException catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? 'An error occurred')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save student: $e')));
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.student == null ? 'Add Student' : 'Edit Student'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(controller: _studentIdController, decoration: const InputDecoration(labelText: 'Student ID'), validator: (v) => v!.isEmpty ? 'Enter a student ID' : null),
              TextFormField(controller: _nameController, decoration: const InputDecoration(labelText: 'Student Name'), validator: (v) => v!.isEmpty ? 'Enter a name' : null),
              TextFormField(controller: _emailController, decoration: const InputDecoration(labelText: 'Email'), validator: (v) => v!.isEmpty || !v.contains('@') ? 'Enter a valid email' : null),
              if (widget.student == null) TextFormField(controller: _passwordController, decoration: const InputDecoration(labelText: 'Password'), obscureText: true, validator: (v) => v!.isEmpty ? 'Enter a password' : null),
              TextFormField(controller: _fatherNameController, decoration: const InputDecoration(labelText: 'Father\'s Name')),
              TextFormField(controller: _motherNameController, decoration: const InputDecoration(labelText: 'Mother\'s Name')),
              TextFormField(controller: _phoneController, decoration: const InputDecoration(labelText: 'Phone Number')),
              TextFormField(controller: _rollNumberController, decoration: const InputDecoration(labelText: 'Roll Number'), keyboardType: TextInputType.number),
              DropdownButtonFormField<String>(
                initialValue: _selectedClass,
                decoration: const InputDecoration(labelText: 'Class'),
                items: _classes.map((String v) => DropdownMenuItem<String>(value: v, child: Text(v))).toList(),
                onChanged: (v) => setState(() => _selectedClass = v),
                validator: (v) => v == null ? 'Select a class' : null,
              ),
              DropdownButtonFormField<String>(
                initialValue: _selectedSection,
                decoration: const InputDecoration(labelText: 'Section'),
                items: _sections.map((String v) => DropdownMenuItem<String>(value: v, child: Text(v))).toList(),
                onChanged: (v) => setState(() => _selectedSection = v),
                validator: (v) => v == null ? 'Select a section' : null,
              ),
              DropdownButtonFormField<String>(
                initialValue: _selectedHouse,
                decoration: const InputDecoration(labelText: 'House'),
                items: _houses.map((String v) => DropdownMenuItem<String>(value: v, child: Text(v))).toList(),
                onChanged: (v) => setState(() => _selectedHouse = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        if (_isLoading) const CircularProgressIndicator() else ElevatedButton(onPressed: _saveStudent, child: Text(widget.student == null ? 'Add' : 'Update')),
      ],
    );
  }
}
