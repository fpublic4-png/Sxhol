import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;

class LectureQuestion {
  final String question;
  final List<String> options;
  final dynamic correctOption; // Can be an int (index) or a String (text)

  LectureQuestion({
    required this.question,
    required this.options,
    required this.correctOption,
  });

  factory LectureQuestion.fromMap(Map<String, dynamic> map) {
    return LectureQuestion(
      question: map['question'] ?? 'No question text',
      options: List<String>.from(
        map['options']?.map((e) => e.toString()) ?? [],
      ),
      correctOption: map['correctOption'],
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
  final Map<int, int> _answers = {}; // Store index of the selected answer
  bool _isLoading = false;
  int _currentPage = 0;

  Future<void> _submitQuiz() async {
    setState(() {
      _isLoading = true;
    });

    int score = 0;
    for (int i = 0; i < widget.questions.length; i++) {
      final question = widget.questions[i];
      final selectedAnswerIndex = _answers[i];

      if (selectedAnswerIndex != null) {
        bool isCorrect = false;
        // The correct option from the DB can be an integer index or a string
        if (question.correctOption is int) {
          isCorrect = selectedAnswerIndex == question.correctOption;
        } else if (question.correctOption is String) {
          // If it's a string, find its index in the options list
          int correctOptionIndex = question.options.indexOf(
            question.correctOption as String,
          );
          if (correctOptionIndex != -1) {
            isCorrect = selectedAnswerIndex == correctOptionIndex;
          }
        }

        if (isCorrect) {
          score++;
        }
      }
    }

    try {
      // Create a new document in the 'student_quiz_submissions' collection
      await FirebaseFirestore.instance
          .collection('student_quiz_submissions')
          .add({
            'studentId': widget.studentId,
            'lectureId': widget.lectureId,
            'chapter': widget.chapter,
            'score': score,
            'totalQuestions': widget.questions.length,
            'answers': _answers.map(
              (key, value) => MapEntry(key.toString(), value),
            ),
            'submittedAt': FieldValue.serverTimestamp(),
          });

      developer.log(
        'Quiz submission saved to student_quiz_submissions for lecture ${widget.lectureId}',
        name: 'myapp.quiz',
      );

      if (mounted) {
        // Pop the dialog
        Navigator.pop(context, true);
        // Show a SnackBar with the score
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Quiz submitted! You got $score out of ${widget.questions.length} correct.',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, s) {
      developer.log(
        'Error submitting quiz',
        name: 'myapp.quiz',
        error: e,
        stackTrace: s,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to submit quiz. Please try again.'),
          ),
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

    return AlertDialog(
      title: Text(
        'Quiz: Question ${_currentPage + 1}/${widget.questions.length}',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              question.question,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ...List.generate(question.options.length, (index) {
              return RadioListTile<int>(
                title: Text(question.options[index]),
                value: index,
                groupValue: _answers[_currentPage],
                onChanged: (int? value) {
                  if (value != null) {
                    setState(() {
                      _answers[_currentPage] = value;
                    });
                  }
                },
              );
            }),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.pop(context, false), // Return false on attempt later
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
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Submit'),
          ),
      ],
    );
  }
}
