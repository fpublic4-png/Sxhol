import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;
import 'package:myapp/lecture_quiz_dialog.dart';
import 'package:myapp/video_player_page.dart';

class ChapterDetailsPage extends StatefulWidget {
  final String subject;
  final String chapter;
  final String studentClass;

  const ChapterDetailsPage({
    super.key,
    required this.subject,
    required this.chapter,
    required this.studentClass,
  });

  @override
  State<ChapterDetailsPage> createState() => _ChapterDetailsPageState();
}

class _ChapterDetailsPageState extends State<ChapterDetailsPage> {
  int _selectedTabIndex = 0;
  bool _isLoading = true;
  String? _error;

  List<QueryDocumentSnapshot> _lectures = [];
  List<QueryDocumentSnapshot> _notes = [];
  List<Map<String, dynamic>> _allPracticeQuestions = [];
  final Map<String, bool> _quizzesTaken = {};

  final Map<int, bool> _showAnswers = {};

  @override
  void initState() {
    super.initState();
    _fetchAllData();
  }

  Future<void> _prefetchQuizResults() async {
    final prefs = await SharedPreferences.getInstance();
    final studentId = prefs.getString('userId');
    if (studentId == null) return;

    final resultsSnapshot = await FirebaseFirestore.instance
        .collection('student_quiz_submissions') // New collection name
        .where('studentId', isEqualTo: studentId)
        .where(
          'chapter',
          isEqualTo: widget.chapter,
        ) // Filter by chapter for efficiency
        .get();

    for (var doc in resultsSnapshot.docs) {
      final data = doc.data();
      final lectureId = data['lectureId'] as String?;
      if (lectureId != null) {
        _quizzesTaken[lectureId] = true;
      }
    }
  }

  Future<void> _fetchAllData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Pre-fetch quiz results at the beginning to prevent delays later.
      await _prefetchQuizResults();

      final classParts = widget.studentClass.split('-');
      final studentClassNumber = classParts[0];
      final studentSection = classParts.length > 1 ? classParts[1] : null;

      final lecturesSnapshot = await FirebaseFirestore.instance
          .collection('lectures')
          .where('chapter', isEqualTo: widget.chapter)
          .where('class', isEqualTo: studentClassNumber)
          .get();

      _lectures = lecturesSnapshot.docs.where((doc) {
        final data = doc.data();
        final docSection = data['section']?.toString();
        return docSection == null ||
            docSection.isEmpty ||
            docSection == studentSection;
      }).toList();

      final materialSnapshot = await FirebaseFirestore.instance
          .collection('material')
          .where('chapter', isEqualTo: widget.chapter)
          .where('class', isEqualTo: studentClassNumber)
          .get();

      final materials = materialSnapshot.docs.where((doc) {
        final data = doc.data();
        final docSection = data['section']?.toString();
        return docSection == null ||
            docSection.isEmpty ||
            docSection == studentSection;
      }).toList();

      _notes = materials.where((doc) => doc['type'] == 'Notes').toList();
      final practiceQuestionSets = materials
          .where((doc) => doc['type'] == 'Practice Questions')
          .toList();

      _allPracticeQuestions = [];
      for (var doc in practiceQuestionSets) {
        final data = doc.data();
        final questions = data['questions'] as List<dynamic>? ?? [];
        for (var q in questions) {
          _allPracticeQuestions.add(q as Map<String, dynamic>);
        }
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e, s) {
      developer.log(
        'Error fetching chapter details',
        name: 'sai_learn.app',
        error: e,
        stackTrace: s,
      );
      if (mounted) {
        setState(() {
          _error = 'An error occurred while fetching data. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showQuizForLecture(DocumentSnapshot lectureDoc) async {
    final lectureId = lectureDoc.id;
    if (!mounted) return;

    if (_quizzesTaken[lectureId] == true) {
      developer.log(
        'Quiz for lecture $lectureId already taken.',
        name: 'QuizLogic',
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final studentId = prefs.getString('userId');

    if (studentId == null) {
      developer.log(
        'Student ID not found. Cannot show quiz.',
        name: 'QuizLogic',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not identify student. Please log in again.'),
          ),
        );
      }
      return;
    }

    final data = lectureDoc.data() as Map<String, dynamic>;
    final questionsData = data['questions'] as List<dynamic>?;

    if (questionsData != null && questionsData.isNotEmpty) {
      final questions = questionsData
          .map((q) => LectureQuestion.fromMap(q as Map<String, dynamic>))
          .toList();
      if (mounted) {
        final result = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return LectureQuizDialog(
              lectureId: lectureId,
              studentId: studentId,
              questions: questions,
              chapter: widget.chapter, // Pass chapter for saving
            );
          },
        );

        if (result == true) {
          setState(() {
            _quizzesTaken[lectureId] = true;
          });
        }
      }
    } else {
      developer.log(
        'No questions found in lecture data for $lectureId.',
        name: 'QuizLogic',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.subject,
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
            Text(
              widget.chapter,
              style: const TextStyle(
                color: Colors.black,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildCustomTabBar(),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 16),
          ),
        ),
      );
    }

    return IndexedStack(
      index: _selectedTabIndex,
      children: [
        _buildLecturesList(),
        _buildNotesList(),
        _buildPracticeQuestionsList(),
      ],
    );
  }

  Widget _buildCustomTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withAlpha(51),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabItem(
              index: 0,
              icon: Icons.videocam_outlined,
              label: 'Lectures',
              count: _lectures.length,
            ),
          ),
          Expanded(
            child: _buildTabItem(
              index: 1,
              icon: Icons.notes_outlined,
              label: 'Notes',
              count: _notes.length,
            ),
          ),
          Expanded(
            child: _buildTabItem(
              index: 2,
              icon: Icons.question_answer_outlined,
              label: 'Practice',
              count: _allPracticeQuestions.length,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem({
    required int index,
    required IconData icon,
    required String label,
    required int count,
  }) {
    bool isSelected = _selectedTabIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTabIndex = index;
        });
      },
      child: LayoutBuilder(builder: (context, constraints) {
        bool isCompact = constraints.maxWidth < 130; // Threshold for compact view

        return Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? Theme.of(context).primaryColor.withAlpha(26)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: isCompact
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      color: isSelected
                          ? Theme.of(context).primaryColor
                          : Colors.grey[600],
                      size: 20,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: TextStyle(
                        color: isSelected
                            ? Theme.of(context).primaryColor
                            : Colors.grey[600],
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      color: isSelected
                          ? Theme.of(context).primaryColor
                          : Colors.grey[600],
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$label ($count)',
                      style: TextStyle(
                        color: isSelected
                            ? Theme.of(context).primaryColor
                            : Colors.grey[600],
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
        );
      }),
    );
  }

  Widget _buildLecturesList() {
    if (_lectures.isEmpty) {
      return _buildEmptyView(
        Icons.videocam_off_outlined,
        'No lectures found for this chapter.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _lectures.length,
      itemBuilder: (context, index) {
        final doc = _lectures[index];
        final data = doc.data() as Map<String, dynamic>;
        final title = data['title'] ?? 'No Title';
        final videoUrl = data['videoUrl'] as String?;
        final lectureId = doc.id;

        final hasQuiz = (data['questions'] as List<dynamic>? ?? []).isNotEmpty;
        final isQuizTaken = _quizzesTaken[lectureId] == true;

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor.withAlpha(26),
              child: Icon(
                Icons.videocam_rounded,
                color: Theme.of(context).primaryColor,
              ),
            ),
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              videoUrl != null && videoUrl.isNotEmpty
                  ? 'Tap to play video'
                  : 'No video URL provided',
            ),
            trailing: hasQuiz
                ? Icon(
                    isQuizTaken ? Icons.check_circle : Icons.quiz,
                    color: isQuizTaken ? Colors.green : Colors.grey,
                  )
                : null,
            onTap: () {
              if (videoUrl != null && videoUrl.isNotEmpty) {
                String finalUrl;
                if (videoUrl.startsWith('http')) {
                  finalUrl = videoUrl;
                } else {
                  finalUrl = 'https://player.vimeo.com/video/$videoUrl';
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => VideoPlayerPage(
                      videoUrl: finalUrl,
                      lectureTitle: title,
                    ),
                  ),
                ).then((_) {
                  _showQuizForLecture(doc);
                });
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Video URL is not available.')),
                );
              }
            },
          ),
        );
      },
    );
  }

  Widget _buildNotesList() {
    if (_notes.isEmpty) {
      return _buildEmptyView(
        Icons.description_outlined,
        'No notes found for this chapter.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      itemCount: _notes.length,
      itemBuilder: (context, index) {
        final doc = _notes[index];
        final data = doc.data() as Map<String, dynamic>;
        final title = data['title'] as String? ?? 'No Title';
        final content = data['content'] as String? ?? 'No content available.';

        return Card(
          margin: const EdgeInsets.only(bottom: 12.0),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor.withAlpha(26),
              child: Icon(
                Icons.notes_rounded,
                color: Theme.of(context).primaryColor,
              ),
            ),
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  content,
                  textAlign: TextAlign.left,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPracticeQuestionsList() {
    if (_allPracticeQuestions.isEmpty) {
      return _buildEmptyView(
        Icons.quiz_outlined,
        'No practice questions found for this chapter.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: _allPracticeQuestions.length,
      itemBuilder: (context, index) {
        final question = _allPracticeQuestions[index];
        final isObjective =
            question.containsKey('options') && question['options'] != null;

        if (isObjective) {
          return _buildObjectiveQuestion(question, index);
        } else {
          return _buildSubjectiveQuestion(question, index);
        }
      },
    );
  }

  Widget _buildObjectiveQuestion(Map<String, dynamic> question, int index) {
    final questionText = question['question'] as String? ?? 'No question text';
    final options =
        (question['options'] as List<dynamic>?)
            ?.map((o) => o.toString())
            .toList() ??
        [];
    final correctAnswer = question['correctAnswer'] as String?;
    final bool isAnswerShown = _showAnswers[index] ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Q${index + 1}: $questionText',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...options.map((option) {
              final isCorrect = option == correctAnswer;
              final color = isAnswerShown && isCorrect
                  ? Colors.green.shade200
                  : Colors.transparent;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: ListTile(dense: true, title: Text(option)),
              );
            }),
            const SizedBox(height: 12),
            if (!isAnswerShown)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _showAnswers[index] = true;
                    });
                  },
                  child: const Text('Show Answer'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectiveQuestion(Map<String, dynamic> question, int index) {
    final questionText = question['question'] as String? ?? 'No question text';
    final answer =
        question['subjectiveAnswer'] as String? ?? 'No answer provided';
    final bool isAnswerShown = _showAnswers[index] ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Q${index + 1}: $questionText',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (isAnswerShown)
              Container(
                padding: const EdgeInsets.all(12.0),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  answer,
                  style: const TextStyle(
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _showAnswers[index] = true;
                    });
                  },
                  child: const Text('Show Answer'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyView(IconData icon, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(color: Colors.grey[500], fontSize: 16),
          ),
        ],
      ),
    );
  }
}
