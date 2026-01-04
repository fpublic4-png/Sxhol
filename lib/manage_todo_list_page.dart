import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class ManageTodoListPage extends StatefulWidget {
  const ManageTodoListPage({super.key});

  @override
  State<ManageTodoListPage> createState() => _ManageTodoListPageState();
}

class _ManageTodoListPageState extends State<ManageTodoListPage> {
  final _formKey = GlobalKey<FormState>();
  String? _task;
  String? _selectedSubject;
  List<String> _subjects = [];
  String? _classTeacherClass;
  String? _classTeacherSection;

  @override
  void initState() {
    super.initState();
    _fetchClassSubjects();
  }

  Future<void> _fetchClassSubjects() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail');

    if (userEmail == null) return;

    final teacherQuery = await FirebaseFirestore.instance
        .collection('teachers')
        .where('email', isEqualTo: userEmail)
        .limit(1)
        .get();

    if (teacherQuery.docs.isEmpty) return;

    final teacherData = teacherQuery.docs.first.data();
    final isClassTeacher = teacherData['isClassTeacher'] ?? false;
    final classTeacherClass = teacherData['classTeacherClass'];
    final classTeacherSection = teacherData['classTeacherSection'];

    if (isClassTeacher && classTeacherClass != null && classTeacherSection != null) {
      final classAndSection = '$classTeacherClass-$classTeacherSection';
      setState(() {
        _classTeacherClass = classTeacherClass;
        _classTeacherSection = classTeacherSection;
      });

      final subjectConfigDoc = await FirebaseFirestore.instance
          .collection('subject_configurations')
          .doc(classAndSection)
          .get();

      if (subjectConfigDoc.exists) {
        final data = subjectConfigDoc.data()!;
        final List<String> allSubjects = [];

        if (data['compulsorySubjects'] is List) {
          allSubjects.addAll(List<String>.from(data['compulsorySubjects']));
        }

        if (data['selectiveSubjectGroups'] is Map) {
          final groups = data['selectiveSubjectGroups'] as Map<String, dynamic>;
          groups.forEach((groupName, subjectList) {
            if (subjectList is List) {
              allSubjects.addAll(List<String>.from(subjectList));
            }
          });
        }

        setState(() {
          _subjects = allSubjects.toSet().toList();
        });
      }
    }
  }

  Future<void> _addTask() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      await FirebaseFirestore.instance.collection('daily_tasks').add({
        'task': _task,
        'subject': _selectedSubject,
        'class_name': _classTeacherClass,
        'section': _classTeacherSection,
        'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'completed': false,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task added successfully')),
      );

      _formKey.currentState!.reset();
      setState(() {
        _selectedSubject = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Manage Daily Tasks', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.2), spreadRadius: 2, blurRadius: 5)],
              ),
              child: Center(
                child: Text('Date: ${DateFormat('MMMM dd, yyyy').format(DateTime.now())}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
              ),
            ),
            const SizedBox(height: 20),
            _buildAddTaskForm(),
            const SizedBox(height: 20),
            const Text("Today's Tasks",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Expanded(child: _buildTasksList()),
          ],
        ),
      ),
    );
  }

  Widget _buildAddTaskForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.2), spreadRadius: 2, blurRadius: 5)],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              decoration: InputDecoration(
                labelText: 'New Task',
                filled: true,
                fillColor: Colors.grey[200],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
              ),
              validator: (value) => value!.isEmpty ? 'Please enter a task' : null,
              onSaved: (value) => _task = value,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedSubject,
              hint: const Text('Select Subject'),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey[200],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
              ),
              items: _subjects.map((subject) {
                return DropdownMenuItem(value: subject, child: Text(subject));
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedSubject = value;
                });
              },
              validator: (value) => value == null ? 'Please select a subject' : null,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _addTask,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Add Task', style: TextStyle(fontSize: 16, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTasksList() {
    if (_classTeacherClass == null || _classTeacherSection == null) {
      return const Center(child: Text('You are not assigned as a class teacher.'));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('daily_tasks')
          .where('class_name', isEqualTo: _classTeacherClass)
          .where('section', isEqualTo: _classTeacherSection)
          .where('date', isEqualTo: DateFormat('yyyy-MM-dd').format(DateTime.now()))
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Something went wrong'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final tasks = snapshot.data!.docs;

        if (tasks.isEmpty) {
          return const Center(child: Text('No tasks added for today yet.'));
        }

        return ListView.builder(
          itemCount: tasks.length,
          itemBuilder: (context, index) {
            final task = tasks[index];
            final taskData = task.data() as Map<String, dynamic>;

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8.0),
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: ListTile(
                title: Text(taskData['task'] ?? 'No Task', style: const TextStyle(fontWeight: FontWeight.w500)),
                subtitle: Text(taskData['subject'] ?? 'No Subject'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () => task.reference.delete(),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
