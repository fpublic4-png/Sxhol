import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class TodoListPopup extends StatefulWidget {
  final VoidCallback onClose;

  const TodoListPopup({super.key, required this.onClose});

  @override
  State<TodoListPopup> createState() => _TodoListPopupState();
}

class _TodoListPopupState extends State<TodoListPopup> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;
  String? _studentClass;
  String? _studentSection;
  String? _studentId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    )..forward();
    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0.0, -1.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));
    _loadStudentData();
  }

  Future<void> _loadStudentData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) {
      if(mounted) setState(() => _isLoading = false);
      return;
    }

    final studentQuery = await FirebaseFirestore.instance
        .collection('students')
        .where('studentId', isEqualTo: userId)
        .limit(1)
        .get();

    if (studentQuery.docs.isNotEmpty) {
      final studentDoc = studentQuery.docs.first;
      if(mounted) {
        setState(() {
          _studentId = studentDoc.id;
          _studentClass = studentDoc.data()['class'];
          _studentSection = studentDoc.data()['section'];
          _isLoading = false;
        });
      }
    } else {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close() {
    _controller.reverse().whenComplete(() {
      widget.onClose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _offsetAnimation,
      child: Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          height: MediaQuery.of(context).size.height * 0.6,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Your To-Do List',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _close,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _studentClass == null || _studentSection == null
                      ? const Center(child: Text('Could not load tasks.'))
                      : Expanded(
                          child: StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('daily_tasks')
                                .where('class_name', isEqualTo: _studentClass)
                                .where('section', isEqualTo: _studentSection)
                                .where('date', isEqualTo: DateFormat('yyyy-MM-dd').format(DateTime.now()))
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              }
                              if (snapshot.hasError) {
                                return const Center(child: Text('Error loading tasks.'));
                              }
                              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                                return const Center(child: Text('No tasks for today.'));
                              }

                              final tasks = snapshot.data!.docs;
                              return ListView.builder(
                                itemCount: tasks.length,
                                itemBuilder: (context, index) {
                                  final task = tasks[index];
                                  final taskId = task.id;
                                  final taskData = task.data() as Map<String, dynamic>;

                                  return StreamBuilder<DocumentSnapshot>(
                                    stream: FirebaseFirestore.instance
                                        .collection('students')
                                        .doc(_studentId)
                                        .collection('student_tasks')
                                        .doc(taskId)
                                        .snapshots(),
                                    builder: (context, studentTaskSnapshot) {
                                      bool isCompleted = false;
                                      if (studentTaskSnapshot.hasData && studentTaskSnapshot.data!.exists) {
                                        final studentTaskData = studentTaskSnapshot.data!.data() as Map<String, dynamic>?;
                                        isCompleted = studentTaskData?['isCompleted'] ?? false;
                                      }

                                      return CheckboxListTile(
                                        title: Text(taskData['task'] ?? 'No Task'),
                                        subtitle: Text(taskData['subject'] ?? 'No Subject'),
                                        value: isCompleted,
                                        onChanged: (bool? value) {
                                          if (value != null && _studentId != null) {
                                            FirebaseFirestore.instance
                                                .collection('students')
                                                .doc(_studentId)
                                                .collection('student_tasks')
                                                .doc(taskId)
                                                .set({
                                              'isCompleted': value,
                                              'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
                                              'dailyTaskId': taskId,
                                            });
                                          }
                                        },
                                        secondary: const Icon(Icons.assignment),
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _close,
                child: const Text('OK'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
