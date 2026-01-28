import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;
import 'task_completion_details_page.dart';
import 'teacher_login_page.dart'; // Import the teacher login page

class ManageTodoListPage extends StatefulWidget {
  const ManageTodoListPage({super.key});

  @override
  _ManageTodoListPageState createState() => _ManageTodoListPageState();
}

class _ManageTodoListPageState extends State<ManageTodoListPage> {
  String? _classTeacherClass;
  String? _classTeacherSection;
  List<String> _subjects = [];
  int _totalStudents = 0;
  bool _isLoading = true;
  String? _errorMessage;
  String? _schoolId;

  DateTime _selectedDate = DateTime.now();
  final _taskController = TextEditingController();
  String? _selectedSubject;

  Future<List<Map<String, dynamic>>>? _tasksWithCountsFuture;

  @override
  void initState() {
    super.initState();
    _initializePage();
  }

  Future<void> _initializePage() async {
    await _fetchTeacherAndSubjectData();
    if (_classTeacherClass != null && mounted) {
      setState(() {
        _tasksWithCountsFuture = _fetchTasksWithCompletionCounts();
        _isLoading = false;
      });
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _fetchTeacherAndSubjectData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final teacherId = prefs.getString('userId'); // Correctly use 'userId'
      final schoolId = prefs.getString('selectedSchoolId');
      if(schoolId != null) {
        setState(() {
          _schoolId = schoolId;
        });
      }

      if (teacherId == null) {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const TeacherLoginPage(),
            ),
          );
        }
        return;
      }

      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('teacherId', isEqualTo: teacherId)
          .limit(1)
          .get();

      if (teacherQuery.docs.isEmpty) {
        if (mounted) {
          setState(() => _errorMessage = 'Could not find your teacher profile.');
        }
        return;
      }

      final teacherData = teacherQuery.docs.first.data();

      final isClassTeacher = teacherData['isClassTeacher'] as bool? ?? false;
      final classTeacherClass = teacherData['classTeacherClass'] as String?;
      final classTeacherSection = teacherData['classTeacherSection'] as String?;

      if (isClassTeacher &&
          classTeacherClass != null &&
          classTeacherSection != null) {
        if (mounted) {
          setState(() {
            _classTeacherClass = classTeacherClass;
            _classTeacherSection = classTeacherSection;
          });
          await _fetchClassDetails();
        }
      } else {
        if (mounted) {
          setState(() =>
              _errorMessage = 'Your profile is not set up as a class teacher.');
        }
      }
    } catch (e, s) {
      developer.log('Error fetching teacher data',
          name: 'myapp.manage_todo_list', error: e, stackTrace: s);
      if (mounted) setState(() => _errorMessage = 'An error occurred: $e');
    }
  }

  Future<void> _fetchClassDetails() async {
    if (!mounted || _classTeacherClass == null || _classTeacherSection == null) return;

    final studentQuery = await FirebaseFirestore.instance
        .collection('students')
        .where('class', isEqualTo: _classTeacherClass)
        .where('section', isEqualTo: _classTeacherSection)
        .get();

    final classAndSection = '$_classTeacherClass-$_classTeacherSection';
    final subjectConfigDoc = await FirebaseFirestore.instance
        .collection('subject_configurations')
        .doc(classAndSection)
        .get();

    List<String> allSubjects = [];
    String? selectedSubject;

    if (subjectConfigDoc.exists) {
      final docData = subjectConfigDoc.data()!;

      final compulsoryData = docData['compulsorySubjects'];
      if (compulsoryData is List) {
        allSubjects.addAll(List<String>.from(compulsoryData));
      }

      final selectiveGroupsData = docData['selectiveSubjectGroups'];
      if (selectiveGroupsData is Map) {
        for (var groupSubjects in selectiveGroupsData.values) {
          if (groupSubjects is List) {
            allSubjects.addAll(List<String>.from(groupSubjects));
          }
        }
      }

      if (allSubjects.isNotEmpty) {
        allSubjects = allSubjects.toSet().toList();
        allSubjects.sort();
        selectedSubject = allSubjects.first;
      }
    }

    if (mounted) {
      setState(() {
        _totalStudents = studentQuery.docs.length;
        _subjects = allSubjects;
        _selectedSubject = selectedSubject;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _fetchTasksWithCompletionCounts() async {
    final dailyTasksSnapshot = await FirebaseFirestore.instance
        .collection('daily_tasks')
        .where('date', isEqualTo: DateFormat('yyyy-MM-dd').format(_selectedDate))
        .where('class_name', isEqualTo: _classTeacherClass)
        .where('section', isEqualTo: _classTeacherSection)
        .get();
    final dailyTasks = dailyTasksSnapshot.docs;

    if (dailyTasks.isEmpty) {
      return [];
    }

    final studentQuery = await FirebaseFirestore.instance
        .collection('students')
        .where('class', isEqualTo: _classTeacherClass)
        .where('section', isEqualTo: _classTeacherSection)
        .get();
    final studentIds = studentQuery.docs.map((doc) => doc.id).toList();

    if (studentIds.isEmpty) {
      return dailyTasks.map((task) => {
        'taskData': task.data(),
        'taskId': task.id,
        'completionCount': 0,
      }).toList();
    }

    final List<Future<QuerySnapshot>> studentTaskFutures = studentIds.map((id) => 
        FirebaseFirestore.instance
            .collection('students')
            .doc(id)
            .collection('student_tasks')
            .where('date', isEqualTo: DateFormat('yyyy-MM-dd').format(_selectedDate))
            .where('isCompleted', isEqualTo: true)
            .get()
    ).toList();

    final List<QuerySnapshot> studentTaskSnapshots = await Future.wait(studentTaskFutures);

    final Map<String, int> completionCounts = {};
    for (final snapshot in studentTaskSnapshots) {
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final String? dailyTaskId = data['dailyTaskId'];
        if (dailyTaskId != null) {
          completionCounts[dailyTaskId] = (completionCounts[dailyTaskId] ?? 0) + 1;
        }
      }
    }

    return dailyTasks.map((task) => {
      'taskData': task.data(),
      'taskId': task.id,
      'completionCount': completionCounts[task.id] ?? 0,
    }).toList();
  }


  Future<void> _addTask() async {
    if (_taskController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a task description.')),
      );
      return;
    }
    if (_subjects.isEmpty || _selectedSubject == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Cannot add task. No subject configured or selected for this class.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    // Create a map for the task data
    Map<String, dynamic> taskData = {
      'class_name': _classTeacherClass,
      'section': _classTeacherSection,
      'date': DateFormat('yyyy-MM-dd').format(_selectedDate),
      'subject': _selectedSubject,
      'task': _taskController.text,
    };

    // Add schoolId if it's not null
    if (_schoolId != null) {
      taskData['schoolId'] = _schoolId;
    }

    await FirebaseFirestore.instance.collection('daily_tasks').add(taskData);

    _taskController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Task added successfully')),
    );
    _refreshTasks();
  }

  Future<void> _refreshTasks() async {
    if (!mounted) return;
    setState(() {
      _tasksWithCountsFuture = _fetchTasksWithCompletionCounts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage To-Do List')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(_errorMessage!, textAlign: TextAlign.center)))
              : Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Date: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.calendar_today),
                          onPressed: () async {
                            final pickedDate = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (pickedDate != null &&
                                pickedDate != _selectedDate) {
                              setState(() => _selectedDate = pickedDate);
                              _refreshTasks();
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _taskController,
                      decoration: const InputDecoration(
                        labelText: 'New Task',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedSubject,
                      items: _subjects.map((subject) {
                        return DropdownMenuItem(
                            value: subject, child: Text(subject));
                      }).toList(),
                      onChanged:
                          _subjects.isEmpty
                              ? null
                              : (value) {
                                  setState(() {
                                    _selectedSubject = value;
                                  });
                                },
                      decoration: const InputDecoration(
                        labelText: 'Subject',
                        border: OutlineInputBorder(),
                      ),
                      disabledHint: Text(
                        _subjects.isEmpty
                            ? 'No subjects configured for this class'
                            : 'Select a subject',
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _addTask,
                      child: const Text('Add Task'),
                    ),
                    const SizedBox(height: 20),
                    const Divider(),
                    Text(
                      'Today\'s Tasks',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _refreshTasks,
                        child: FutureBuilder<List<Map<String, dynamic>>>(
                          future: _tasksWithCountsFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            }
                            if (snapshot.hasError) {
                              return Center(
                                  child: Text('Error: ${snapshot.error}'));
                            }
                            if (!snapshot.hasData || snapshot.data!.isEmpty) {
                              return const Center(
                                  child: Text('No tasks for today.'));
                            }

                            final tasks = snapshot.data!;
                            return ListView.builder(
                              itemCount: tasks.length,
                              itemBuilder: (context, index) {
                                final taskInfo = tasks[index];
                                final taskData = taskInfo['taskData']
                                    as Map<String, dynamic>;
                                final taskId = taskInfo['taskId'];
                                final completionCount =
                                    taskInfo['completionCount'];
                                final subject = taskData['subject'] ?? 'No Subject';

                                return Card(
                                  margin: const EdgeInsets.symmetric(
                                      vertical: 8.0),
                                  child: ListTile(
                                    title: Text(taskData['task'] ?? 'No Task'),
                                    subtitle: Text(subject),
                                    trailing: Text(
                                      '$completionCount / $_totalStudents',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16),
                                    ),
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              TaskCompletionDetailsPage(
                                            taskId: taskId,
                                            taskDescription: taskData['task'] ?? 'No Task',
                                            subject: subject,
                                            className: _classTeacherClass!,
                                            section: _classTeacherSection!,
                                          ),
                                        ),
                                      );
                                    },
                                    onLongPress: () async {
                                      await FirebaseFirestore.instance
                                          .collection('daily_tasks')
                                          .doc(taskId)
                                          .delete();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(const SnackBar(
                                        content: Text('Task deleted'),
                                        backgroundColor: Colors.red,
                                      ));
                                      _refreshTasks();
                                    },
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ]),
                ),
                bottomNavigationBar: _schoolId != null ? 
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16.0),
                    color: Colors.grey[200],
                    child: Text(
                      'School ID: $_schoolId',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ) : null,
    );
  }
}