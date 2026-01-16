import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:myapp/migration_tool.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ManageStudentsPage extends StatefulWidget {
  const ManageStudentsPage({super.key});

  @override
  State<ManageStudentsPage> createState() => _ManageStudentsPageState();
}

class _ManageStudentsPageState extends State<ManageStudentsPage> {
  bool _isClassTeacher = false;
  String? _classTeacherClass;
  String? _classTeacherSection;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchTeacherData();
  }

  Future<void> _fetchTeacherData() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail');

    if (userEmail != null) {
      try {
        final teacherQuery = await FirebaseFirestore.instance
            .collection('teachers')
            .where('email', isEqualTo: userEmail)
            .limit(1)
            .get();

        if (teacherQuery.docs.isNotEmpty) {
          final teacherData = teacherQuery.docs.first.data();

          final rawSection = teacherData['classTeacherSection'] as String?;
          String? normalizedSection;
          if (rawSection != null) {
            normalizedSection = rawSection.replaceAll(RegExp(r'section|sec', caseSensitive: false), '').trim();
          }

          if (mounted) {
            setState(() {
              _isClassTeacher = teacherData['isClassTeacher'] ?? false;
              _classTeacherClass = teacherData['classTeacherClass'];
              _classTeacherSection = normalizedSection;
              _isLoading = false;
            });
          }
        } else {
          if (mounted) setState(() => _isLoading = false);
        }
      } catch (e) {
        if (mounted) setState(() => _isLoading = false);
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Students'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: ElevatedButton.icon(
              onPressed: () => MigrationTool.migrateStudents(context),
              icon: const Icon(Icons.sync, color: Colors.white),
              label: const Text(
                'Migrate Students',
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _isClassTeacher && _classTeacherClass != null && _classTeacherSection != null
              ? StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('students')
                      .where('class', isEqualTo: _classTeacherClass)
                      .where('section', isEqualTo: _classTeacherSection)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(child: Text('Something went wrong'));
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final students = snapshot.data!.docs;

                    if (students.isEmpty) {
                      return const Center(
                        child: Text(
                          'No students found in your class.',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: students.length,
                      itemBuilder: (context, index) {
                        final student = students[index];
                        final data = student.data() as Map<String, dynamic>;
                        final studentName = data['studentName'] ?? 'N/A';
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
                                IconButton(icon: const Icon(Icons.edit, color: Colors.green), onPressed: () => _showAddStudentDialog(context: context, student: student)),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => FirebaseFirestore.instance.collection('students').doc(student.id).delete(),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                )
              : const Center(
                  child: Text('You are not assigned as a class teacher.', style: TextStyle(fontSize: 18, color: Colors.grey)),
                ),
      floatingActionButton: _isLoading || !_isClassTeacher
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showAddStudentDialog(context: context),
              icon: const Icon(Icons.add),
              label: const Text('Add Student'),
              backgroundColor: Colors.green,
            ),
    );
  }

  void _showAddStudentDialog({required BuildContext context, DocumentSnapshot? student}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AddStudentDialog(student: student, classTeacherClass: _classTeacherClass, classTeacherSection: _classTeacherSection);
      },
    );
  }
}

class AddStudentDialog extends StatefulWidget {
  final DocumentSnapshot? student;
  final String? classTeacherClass;
  final String? classTeacherSection;

  const AddStudentDialog({super.key, this.student, this.classTeacherClass, this.classTeacherSection});

  @override
  State<AddStudentDialog> createState() => _AddStudentDialogState();
}

class _AddStudentDialogState extends State<AddStudentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _studentIdController = TextEditingController();
  final _studentNameController = TextEditingController();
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
      _studentNameController.text = data['studentName'] ?? '';
      _emailController.text = data['email'] ?? '';
      _fatherNameController.text = data['fatherName'] ?? '';
      _motherNameController.text = data['motherName'] ?? '';
      _phoneController.text = data['phone'] ?? '';
      _rollNumberController.text = data['rollNumber']?.toString() ?? '';
      _selectedClass = data['class'];
      _selectedSection = data['section'];
      _selectedHouse = data['house'];
    } else {
      _selectedClass = widget.classTeacherClass;
      _selectedSection = widget.classTeacherSection;
    }
  }

  Future<void> _saveStudent() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        UserCredential? userCredential;

        // Explicitly normalize the section before saving
        String? finalSection = _selectedSection;
        if (finalSection != null) {
            finalSection = finalSection.replaceAll(RegExp(r'section|sec', caseSensitive: false), '').trim();
        }

        if (widget.student == null) {
          userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: _emailController.text.trim(), password: _passwordController.text);
        }

        final studentData = {
          'studentId': _studentIdController.text,
          'studentName': _studentNameController.text,
          'email': _emailController.text.trim(),
          'fatherName': _fatherNameController.text,
          'motherName': _motherNameController.text,
          'phone': _phoneController.text,
          'rollNumber': int.tryParse(_rollNumberController.text) ?? 0,
          'class': _selectedClass,
          'section': finalSection, // Use the explicitly normalized value
          'house': _selectedHouse,
          if (userCredential != null) 'uid': userCredential.user!.uid,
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
    final isClassTeacherAdding = widget.classTeacherClass != null;
    return AlertDialog(
      title: Text(widget.student == null ? 'Add Student' : 'Edit Student'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(controller: _studentIdController, decoration: const InputDecoration(labelText: 'Student ID'), validator: (v) => v!.isEmpty ? 'Enter a student ID' : null),
              TextFormField(controller: _studentNameController, decoration: const InputDecoration(labelText: 'Student Name'), validator: (v) => v!.isEmpty ? 'Enter a name' : null),
              TextFormField(controller: _emailController, decoration: const InputDecoration(labelText: 'Email'), validator: (v) => v!.isEmpty || !v.contains('@') ? 'Enter a valid email' : null),
              if (widget.student == null) TextFormField(controller: _passwordController, decoration: const InputDecoration(labelText: 'Password'), obscureText: true, validator: (v) => v!.isEmpty ? 'Enter a password' : null),
              TextFormField(controller: _fatherNameController, decoration: const InputDecoration(labelText: 'Father\'s Name')),
              TextFormField(controller: _motherNameController, decoration: const InputDecoration(labelText: 'Mother\'s Name')),
              TextFormField(controller: _phoneController, decoration: const InputDecoration(labelText: 'Phone Number')),
              TextFormField(controller: _rollNumberController, decoration: const InputDecoration(labelText: 'Roll Number'), keyboardType: TextInputType.number),
              DropdownButtonFormField<String>(
                value: _selectedClass, decoration: const InputDecoration(labelText: 'Class'),
                items: _classes.map((String v) => DropdownMenuItem<String>(value: v, child: Text(v))).toList(),
                onChanged: isClassTeacherAdding ? null : (v) => setState(() => _selectedClass = v),
                validator: (v) => v == null ? 'Select a class' : null,
              ),
              DropdownButtonFormField<String>(
                value: _selectedSection, decoration: const InputDecoration(labelText: 'Section'),
                items: _sections.map((String v) => DropdownMenuItem<String>(value: v, child: Text(v))).toList(),
                onChanged: isClassTeacherAdding ? null : (v) => setState(() => _selectedSection = v),
                validator: (v) => v == null ? 'Select a section' : null,
              ),
              DropdownButtonFormField<String>(
                value: _selectedHouse, decoration: const InputDecoration(labelText: 'House'),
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
