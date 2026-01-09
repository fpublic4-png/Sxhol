import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

// --- Models ---

class PracticeQuestion {
  String question;
  String type;
  List<String> options;
  int? correctAnswerIndex; // Use an index for the correct answer
  String? subjectiveAnswer;

  PracticeQuestion({
    this.question = '',
    this.type = 'Objective',
    List<String>? options,
    this.correctAnswerIndex,
    this.subjectiveAnswer,
  }) : options = options ?? ['', '', '', ''];
}

// --- Main Page ---

class UploadContentPage extends StatefulWidget {
  const UploadContentPage({super.key});

  @override
  State<UploadContentPage> createState() => _UploadContentPageState();
}

class _UploadContentPageState extends State<UploadContentPage> {
  bool _isLectureView = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: const Text(
          'Upload Content',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF00695C),
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _TabButton(
                    text: 'Upload Lectures',
                    isSelected: _isLectureView,
                    onTap: () => setState(() => _isLectureView = true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TabButton(
                    text: 'Upload Materials',
                    isSelected: !_isLectureView,
                    onTap: () => setState(() => _isLectureView = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _isLectureView
                  ? const UploadLecturesScreen()
                  : const UploadMaterialsScreen(),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Custom Tab Button ---

class _TabButton extends StatelessWidget {
  final String text;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.text,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color selectedColor = Colors.teal.shade700;
    final Color deselectedTextColor = Colors.black54;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? selectedColor : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? selectedColor : Colors.grey.shade300,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: selectedColor.withOpacity(0.3),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : deselectedTextColor,
            ),
          ),
        ),
      ),
    );
  }
}

// --- Upload Lectures Screen ---

class UploadLecturesScreen extends StatefulWidget {
  const UploadLecturesScreen({super.key});

  @override
  _UploadLecturesScreenState createState() => _UploadLecturesScreenState();
}

class _UploadLecturesScreenState extends State<UploadLecturesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _videoUrlController = TextEditingController();
  final _question1Controller = TextEditingController();
  final _q1Option1Controller = TextEditingController();
  final _q1Option2Controller = TextEditingController();
  final _q1Option3Controller = TextEditingController();
  final _q1Option4Controller = TextEditingController();
  int? _q1CorrectOption;
  final _question2Controller = TextEditingController();
  final _q2Option1Controller = TextEditingController();
  final _q2Option2Controller = TextEditingController();
  final _q2Option3Controller = TextEditingController();
  final _q2Option4Controller = TextEditingController();
  int? _q2CorrectOption;

  String? _selectedClassSection;
  String? _selectedSubject;
  String? _selectedChapter;
  String? _teacherId;
  String? _error;

  List<String> _classSections = [];
  List<String> _subjects = [];
  List<String> _chapters = [];

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTeacherData();
  }

  Future<void> _loadTeacherData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final teacherId = prefs.getString('teacherId');

      if (teacherId == null) {
        setState(() {
          _error = 'Error: teacherId is null. Please log in again.';
          _isLoading = false;
        });
        return;
      }

      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('teacherId', isEqualTo: teacherId)
          .get();
      if (teacherQuery.docs.isNotEmpty) {
        final teacherData = teacherQuery.docs.first.data();
        final List<String> subjects = teacherData['subjects'] != null
            ? List<String>.from(teacherData['subjects'])
            : [];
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
            _teacherId = teacherId;
            _subjects = subjects;
            _classSections = classSections;
          });
        }
      } else {
        setState(() {
          _error =
              'Error: Teacher document not found for teacherId: $teacherId';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'An error occurred while loading data: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

   Future<void> _loadChapters(String classSection, String subject) async {
    if (!mounted) return;

    setState(() {
      _chapters = [];
      _selectedChapter = null;
    });

    try {
      final classParts = classSection.split('-');
      final className = classParts[0].trim();
      final sectionName = classParts.length > 1 ? classParts[1].trim() : null;
      final subjectClean = subject.toLowerCase().trim();

      Query query = FirebaseFirestore.instance
          .collection('chapters')
          .where('class', isEqualTo: className)
          .where('subject', isEqualTo: subjectClean);

      if (sectionName != null) {
        query = query.where('section', isEqualTo: sectionName);
      }

      final chaptersSnapshot = await query.get();

      if (mounted) {
        //
        // **FIXED DATA PARSING:** This code now safely checks if the document
        // data and the 'name' field exist before trying to use them.
        // This prevents the app from crashing if the data is malformed.
        //
        final chapterNames = chaptersSnapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>?;
          return data?['name'] as String?; // Safely get the name
        }).where((name) => name != null && name.isNotEmpty) // Filter out any null or empty names
          .cast<String>()
          .toSet()
          .toList();

        setState(() {
          _chapters = chapterNames;
        });

        if (chapterNames.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No chapters found for this class and subject.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e, s) {
      // Catch and log the specific error for better debugging
      debugPrint('Error loading chapters: $e');
      debugPrint(s.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('An error occurred while loading chapters.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _uploadLecture() async {
    if (_formKey.currentState!.validate()) {
      final classSectionParts = _selectedClassSection!.split('-');
      final className = classSectionParts[0];
      final section = classSectionParts[1];

      await FirebaseFirestore.instance.collection('lectures').add({
        'title': _titleController.text,
        'description': _descriptionController.text,
        'videoUrl': _videoUrlController.text,
        'class': className,
        'section': section,
        'subject': _selectedSubject,
        'chapter': _selectedChapter,
        'teacherId': _teacherId,
        'createdAt': FieldValue.serverTimestamp(),
        'questions': [
          {
            'question': _question1Controller.text,
            'options': [
              _q1Option1Controller.text,
              _q1Option2Controller.text,
              _q1Option3Controller.text,
              _q1Option4Controller.text,
            ],
            'correctOption': _q1CorrectOption,
          },
          {
            'question': _question2Controller.text,
            'options': [
              _q2Option1Controller.text,
              _q2Option2Controller.text,
              _q2Option3Controller.text,
              _q2Option4Controller.text,
            ],
            'correctOption': _q2CorrectOption,
          },
        ],
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lecture uploaded successfully')),
      );
      _formKey.currentState!.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.red, fontSize: 16),
              ),
            ),
          )
        : Column(
            children: [
              _buildLectureForm(),
              const SizedBox(height: 20),
              _buildLectureHistory(),
            ],
          );
  }

  Widget _buildLectureForm() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Upload New Lecture',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF004D40),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Provide a YouTube link and details for your lecture.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              _buildTextFormField(
                label: 'Lecture Title',
                hint: 'e.g., Introduction to Algebra',
                controller: _titleController,
              ),
              _buildTextFormField(
                label: 'Description',
                hint: 'Briefly describe the lecture content...',
                controller: _descriptionController,
                maxLines: 3,
              ),
              _buildTextFormField(
                label: 'YouTube Video URL',
                hint: 'https://youtube.com/watch?v=...',
                controller: _videoUrlController,
              ),
              _buildDropdown(
                label: 'Class & Section',
                hint: 'Select a class',
                value: _selectedClassSection,
                items: _classSections,
                onChanged: (val) {
                  setState(() {
                    _selectedClassSection = val;
                    _selectedSubject = null;
                    _chapters = [];
                    _selectedChapter = null;
                  });
                },
              ),
              _buildDropdown(
                label: 'Subject',
                hint: 'Select Subject',
                value: _selectedSubject,
                items: _subjects,
                onChanged: (val) {
                  setState(() {
                    _selectedSubject = val;
                    if (_selectedClassSection != null) {
                      _loadChapters(_selectedClassSection!, val!);
                    }
                  });
                },
              ),
              _buildDropdown(
                label: 'Chapter',
                hint: 'Select Chapter',
                value: _selectedChapter,
                items: _chapters,
                onChanged: (val) => setState(() => _selectedChapter = val),
              ),
              const SizedBox(height: 20),
              const Text(
                'Objective Questions',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              _buildQuestionForm(
                1,
                _question1Controller,
                _q1Option1Controller,
                _q1Option2Controller,
                _q1Option3Controller,
                _q1Option4Controller,
                _q1CorrectOption,
                (value) => setState(() => _q1CorrectOption = value),
              ),
              _buildQuestionForm(
                2,
                _question2Controller,
                _q2Option1Controller,
                _q2Option2Controller,
                _q2Option3Controller,
                _q2Option4Controller,
                _q2CorrectOption,
                (value) => setState(() => _q2CorrectOption = value),
              ),
              const SizedBox(height: 20),
              _buildUploadButton(
                text: 'Upload Lecture',
                icon: Icons.upload,
                onPressed: _uploadLecture,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionForm(
    int questionNumber,
    TextEditingController questionController,
    TextEditingController option1Controller,
    TextEditingController option2Controller,
    TextEditingController option3Controller,
    TextEditingController option4Controller,
    int? correctOption,
    ValueChanged<int?> onCorrectOptionChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Question $questionNumber',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          _buildTextFormField(
            label: 'Question',
            controller: questionController,
            hint: 'Type the question text here...',
          ),
          const SizedBox(height: 10),
          const Text(
            'Options & Correct Answer',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          ...List.generate(4, (index) {
            return RadioListTile<int>(
              value: index + 1,
              groupValue: correctOption,
              onChanged: onCorrectOptionChanged,
              title: TextFormField(
                controller: [
                  option1Controller,
                  option2Controller,
                  option3Controller,
                  option4Controller,
                ][index],
                decoration: InputDecoration(
                  labelText: 'Option ${index + 1}',
                  filled: true,
                  fillColor: Colors.grey[50],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildLectureHistory() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lecture History',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF004D40),
              ),
            ),
            const SizedBox(height: 10),
            if (_teacherId == null)
              const Center(
                child: Text(
                  'Login to see your history.',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('lectures')
                    .where('teacherId', isEqualTo: _teacherId)
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text('Error: ${snapshot.error}');
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'No lectures uploaded yet.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  }
                  final lectures = snapshot.data!.docs;
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: lectures.length,
                    itemBuilder: (context, index) {
                      final lecture = lectures[index];
                      return ListTile(
                        title: Text(lecture['title']),
                        subtitle: Text(
                          '${lecture['class']}-${lecture['section']} | ${lecture['subject']}',
                        ),
                        onTap: () async {
                          final url = lecture['videoUrl'];
                          if (await canLaunch(url)) {
                            await launch(url);
                          } else {
                            throw 'Could not launch $url';
                          }
                        },
                      );
                    },
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

// --- Upload Materials Screen ---

class UploadMaterialsScreen extends StatefulWidget {
  const UploadMaterialsScreen({super.key});

  @override
  _UploadMaterialsScreenState createState() => _UploadMaterialsScreenState();
}

class _UploadMaterialsScreenState extends State<UploadMaterialsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  String _materialType = 'Notes';
  final _notesController = TextEditingController();
  List<PracticeQuestion> _questions = [];

  String? _selectedClassSection;
  String? _selectedSubject;
  String? _selectedChapter;
  String? _teacherId;
  String? _error;

  List<String> _classSections = [];
  List<String> _subjects = [];
  List<String> _chapters = [];

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTeacherData();
  }

  Future<void> _loadTeacherData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final teacherId = prefs.getString('teacherId');

      if (teacherId == null) {
        setState(() {
          _error = 'Error: teacherId is null. Please log in again.';
          _isLoading = false;
        });
        return;
      }

      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('teacherId', isEqualTo: teacherId)
          .get();
      if (teacherQuery.docs.isNotEmpty) {
        final teacherData = teacherQuery.docs.first.data();
        final List<String> subjects = teacherData['subjects'] != null
            ? List<String>.from(teacherData['subjects'])
            : [];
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
            _teacherId = teacherId;
            _subjects = subjects;
            _classSections = classSections;
          });
        }
      } else {
        setState(() {
          _error =
              'Error: Teacher document not found for teacherId: $teacherId';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'An error occurred while loading data: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

   Future<void> _loadChapters(String classSection, String subject) async {
    if (!mounted) return;

    setState(() {
      _chapters = [];
      _selectedChapter = null;
    });

    try {
      final classParts = classSection.split('-');
      final className = classParts[0].trim();
      final sectionName = classParts.length > 1 ? classParts[1].trim() : null;
      final subjectClean = subject.toLowerCase().trim();

      Query query = FirebaseFirestore.instance
          .collection('chapters')
          .where('class', isEqualTo: className)
          .where('subject', isEqualTo: subjectClean);

      if (sectionName != null) {
        query = query.where('section', isEqualTo: sectionName);
      }

      final chaptersSnapshot = await query.get();

      if (mounted) {
        //
        // **FIXED DATA PARSING:** This code now safely checks if the document
        // data and the 'name' field exist before trying to use them.
        // This prevents the app from crashing if the data is malformed.
        //
        final chapterNames = chaptersSnapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>?;
          return data?['name'] as String?; // Safely get the name
        }).where((name) => name != null && name.isNotEmpty) // Filter out any null or empty names
          .cast<String>()
          .toSet()
          .toList();

        setState(() {
          _chapters = chapterNames;
        });

        if (chapterNames.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No chapters found for this class and subject.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e, s) {
      // Catch and log the specific error for better debugging
      debugPrint('Error loading chapters: $e');
      debugPrint(s.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('An error occurred while loading chapters.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _uploadMaterial() async {
    if (_formKey.currentState!.validate()) {
      final classSectionParts = _selectedClassSection!.split('-');
      final className = classSectionParts[0];
      final section = classSectionParts[1];

      final materialData = {
        'title': _titleController.text,
        'type': _materialType,
        'class': className,
        'section': section,
        'subject': _selectedSubject,
        'chapter': _selectedChapter,
        'teacherId': _teacherId,
        'createdAt': FieldValue.serverTimestamp(),
        'content': _materialType == 'Notes' ? _notesController.text : null,
        'questions': _materialType == 'Practice Questions'
            ? _questions.map((q) {
                if (q.type == 'Objective') {
                  // For Objective questions, save options and the correct answer text
                  return {
                    'question': q.question,
                    'type': q.type,
                    'options': q.options,
                    'correctAnswer': q.correctAnswerIndex != null
                        ? q.options[q.correctAnswerIndex!]
                        : null,
                  };
                } else {
                  // For Subjective questions, only save the subjective answer
                  return {
                    'question': q.question,
                    'type': q.type,
                    'subjectiveAnswer': q.subjectiveAnswer,
                  };
                }
              }).toList()
            : null,
      };

      await FirebaseFirestore.instance.collection('material').add(materialData);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Material uploaded successfully')),
      );
      _formKey.currentState!.reset();
      setState(() {
        _questions = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.red, fontSize: 16),
              ),
            ),
          )
        : Column(
            children: [
              _buildMaterialForm(),
              const SizedBox(height: 20),
              _buildMaterialHistory(),
            ],
          );
  }

  Widget _buildMaterialForm() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Upload New Material',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF004D40),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Upload notes or practice questions for your students.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              _buildTextFormField(
                label: 'Material Title',
                hint: 'e.g., Chapter 5 Notes',
                controller: _titleController,
              ),
              _buildDropdown(
                label: 'Material Type',
                hint: 'Select Type',
                value: _materialType,
                items: ['Notes', 'Practice Questions'],
                onChanged: (val) => setState(() => _materialType = val!),
              ),
              _buildDropdown(
                label: 'Class & Section',
                hint: 'Select a class',
                value: _selectedClassSection,
                items: _classSections,
                onChanged: (val) {
                  setState(() {
                    _selectedClassSection = val;
                    _selectedSubject = null;
                    _chapters = [];
                    _selectedChapter = null;
                  });
                },
              ),
              _buildDropdown(
                label: 'Subject',
                hint: 'Select Subject',
                value: _selectedSubject,
                items: _subjects,
                onChanged: (val) {
                  setState(() {
                    _selectedSubject = val;
                    if (_selectedClassSection != null) {
                      _loadChapters(_selectedClassSection!, val!);
                    }
                  });
                },
              ),
              _buildDropdown(
                label: 'Chapter',
                hint: 'Select Chapter',
                value: _selectedChapter,
                items: _chapters,
                onChanged: (val) => setState(() => _selectedChapter = val),
              ),
              if (_materialType == 'Notes')
                _buildTextFormField(
                  label: 'Notes Content',
                  hint: 'Type your notes here...',
                  controller: _notesController,
                  maxLines: 5,
                ),
              if (_materialType == 'Practice Questions') ...[
                const SizedBox(height: 20),
                const Text(
                  'Questions',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _questions.length,
                  itemBuilder: (context, index) {
                    return _buildPracticeQuestionForm(index, _questions[index]);
                  },
                ),
                ElevatedButton.icon(
                  onPressed: _addQuestion,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Question to Set'),
                  style: ElevatedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.teal,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              _buildUploadButton(
                text: 'Upload Material',
                icon: Icons.upload_file,
                onPressed: _uploadMaterial,
              ),
            ],
          ),
        ),
      ),
    );
  }

 Widget _buildPracticeQuestionForm(int index, PracticeQuestion question) {
  return Card(
    elevation: 1,
    margin: const EdgeInsets.symmetric(vertical: 8.0),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${index + 1}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                onPressed: () => _removeQuestion(index),
              ),
            ],
          ),
          _buildTextFormField(
            label: 'Question',
            controller: TextEditingController(text: question.question),
            onChanged: (val) => question.question = val,
            hint: 'Type the question text here...',
          ),
          _buildDropdown(
            label: 'Question Type',
            value: question.type,
            items: ['Objective', 'Subjective'],
            onChanged: (val) => setState(() => question.type = val!),
            hint: 'Select Type',
          ),

          if (question.type == 'Objective') ...[
            const SizedBox(height: 10),
            const Text(
              'Options & Correct Answer',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            ...List.generate(4, (i) {
              return RadioListTile<int>(
                // Changed to <int>
                value: i, // The value is now the index
                groupValue:
                    question.correctAnswerIndex, // Use the new index property
                onChanged: (val) {
                  setState(() {
                    question.correctAnswerIndex =
                        val; // Update the index on change
                  });
                },
                title: TextFormField(
                  initialValue: question.options[i],
                  onChanged: (val) => question.options[i] = val,
                  decoration: InputDecoration(
                    labelText: 'Option ${i + 1}',
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                ),
              );
            }),
          ],
          if (question.type == 'Subjective')
            _buildTextFormField(
              label: 'Answer',
              controller: TextEditingController(
                text: question.subjectiveAnswer,
              ),
              onChanged: (val) => question.subjectiveAnswer = val,
              maxLines: 3,
              hint: 'Provide the answer here...',
            ),
        ],
      ),
    ),
  );
}

  void _addQuestion() {
    setState(() {
      _questions.add(PracticeQuestion());
    });
  }

void _removeQuestion(int index) {
  setState(() {
    _questions.removeAt(index);
  });
}

  Widget _buildMaterialHistory() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Material History',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF004D40),
              ),
            ),
            const SizedBox(height: 10),
            if (_teacherId == null)
              const Center(
                child: Text(
                  'Login to see your history.',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('material')
                    .where('teacherId', isEqualTo: _teacherId)
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text('Error: ${snapshot.error}');
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'No materials uploaded yet.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  }
                  final materials = snapshot.data!.docs;
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: materials.length,
                    itemBuilder: (context, index) {
                      final material = materials[index];
                      return ListTile(
                        title: Text(material['title']),
                        subtitle: Text(
                          '${material['class']}-${material['section']} | ${material['subject']} | ${material['type']}',
                        ),
                      );
                    },
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

// --- Common Form Widgets ---

Widget _buildTextFormField({
  required String label,
  required TextEditingController controller,
  String hint = '',
  int maxLines = 1,
  ValueChanged<String>? onChanged,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _buildDropdown({
  required String label,
  required String? value,
  required List<String> items,
  required ValueChanged<String?> onChanged,
  required String hint,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          hint: Text(hint),
          items: items
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
          validator: (value) => value == null && items.isNotEmpty
              ? 'Please select an option'
              : null,
        ),
      ],
    ),
  );
}

Widget _buildUploadButton({
  required String text,
  required IconData icon,
  required VoidCallback onPressed,
}) {
  return SizedBox(
    width: double.infinity,
    child: ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(text),
      style: ElevatedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: Colors.teal.shade700,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 2,
      ),
    ),
  );
}
