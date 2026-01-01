import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;

class LectureQuestion {
  final String question;
  final List<String> options;
  final String correctOption;

  LectureQuestion({
    required this.question,
    required this.options,
    required this.correctOption,
  });

  factory LectureQuestion.fromMap(Map<String, dynamic> map) {
    return LectureQuestion(
      question: map['question'] as String? ?? 'No question text',
      options: List<String>.from((map['options'] as List<dynamic>? ?? []).map((e) => e.toString())),
      correctOption: map['correctAnswer'] as String? ?? '',
    );
  }
}

class LectureQuizDialog extends StatefulWidget {
  final String lectureId;
  final String studentId;
  final String chapter;
  final List<LectureQuestion> questions;

  const LectureQuizDialog({
    super.key,
    required this.lectureId,
    required this.studentId,
    required this.chapter,
    required this.questions,
  });

  @override
  State<LectureQuizDialog> createState() => _LectureQuizDialogState();
}

class _LectureQuizDialogState extends State<LectureQuizDialog> {
  final Map<int, String> _answers = {};
  bool _isLoading = false;
  int _currentPage = 0;

  void _showScoreDialog(int score, int total) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Quiz Submitted!'),
        content: Text('You scored $score out of $total.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close score dialog
              Navigator.of(context).pop(true); // Close quiz dialog and signal success
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitQuiz() async {
    if (_answers.length != widget.questions.length) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please answer all questions before submitting.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      int correctAnswers = 0;
      // This creates a list of maps, which is a Firestore-compatible format.
      final List<Map<String, String>> formattedAnswers = [];

      for (int i = 0; i < widget.questions.length; i++) {
        final question = widget.questions[i];
        final selectedAnswer = _answers[i] ?? '';
        if (selectedAnswer == question.correctOption) {
          correctAnswers++;
        }
        formattedAnswers.add({
          'question': question.question,
          'selectedAnswer': selectedAnswer,
          'correctAnswer': question.correctOption,
        });
      }

      await FirebaseFirestore.instance.collection('student_quiz_submissions').add({
        'lectureId': widget.lectureId,
        'studentId': widget.studentId,
        'chapter': widget.chapter,
        'answers': formattedAnswers, // Use the new formatted list
        'score': correctAnswers,
        'totalQuestions': widget.questions.length,
        'submittedAt': FieldValue.serverTimestamp(),
      });

      _showScoreDialog(correctAnswers, widget.questions.length);

    } catch (e, s) {
      developer.log('Failed to submit quiz', name: 'QuizDialog', error: e, stackTrace: s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to submit quiz. Please try again.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.questions[_currentPage];
    final isLastPage = _currentPage == widget.questions.length - 1;

    return PopScope(
      canPop: false, // Prevents closing with the system back button
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Question ${_currentPage + 1}/${widget.questions.length}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.deepPurple),
              ),
              const SizedBox(height: 20),
              Text(question.question, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 16),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: question.options.map((option) {
                  return RadioListTile<String>(
                    title: Text(option),
                    value: option,
                    groupValue: _answers[_currentPage],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _answers[_currentPage] = value;
                        });
                      }
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    // Changed from 'Cancel' to 'Attempt Later'
                    onPressed: () => Navigator.of(context).pop(false), // Signal that quiz was not completed
                    child: const Text('Attempt Later'),
                  ),
                  if (_currentPage > 0)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _currentPage--;
                        });
                      },
                      child: const Text('Back'),
                    ),
                  const SizedBox(width: 8),
                  if (!isLastPage)
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _currentPage++;
                        });
                      },
                      child: const Text('Next'),
                    ),
                  if (isLastPage)
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submitQuiz,
                      child: _isLoading
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)))
                          : const Text('Submit'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
