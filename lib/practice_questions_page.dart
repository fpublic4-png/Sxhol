import 'package:flutter/material.dart';

class PracticeQuestionsPage extends StatefulWidget {
  final String title;
  final List<dynamic> questions;

  const PracticeQuestionsPage({
    super.key,
    required this.title,
    required this.questions,
  });

  @override
  State<PracticeQuestionsPage> createState() => _PracticeQuestionsPageState();
}

class _PracticeQuestionsPageState extends State<PracticeQuestionsPage> {
  Map<int, dynamic> _selectedAnswers = {};
  bool _submitted = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: widget.questions.length,
        itemBuilder: (context, index) {
          final question = widget.questions[index] as Map<String, dynamic>;
          return _buildQuestionCard(question, index);
        },
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton(
          onPressed: () {
            setState(() {
              _submitted = true;
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).primaryColor,
            padding: const EdgeInsets.all(16.0),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          child: const Text('Check Answers'),
        ),
      ),
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> question, int index) {
    final type = question['type'] as String? ?? 'subjective';

    if (type == 'objective') {
      return _buildObjectiveQuestion(question, index);
    } else {
      return _buildSubjectiveQuestion(question, index);
    }
  }

  Widget _buildObjectiveQuestion(Map<String, dynamic> question, int index) {
    final questionText = question['question'] as String? ?? 'No question text';
    final options = (question['options'] as List<dynamic>?)?.map((o) => o.toString()).toList() ?? [];
    final correctAnswer = question['answer'];

    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      elevation: 4,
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
              final isSelected = _selectedAnswers[index] == option;
              final isCorrect = correctAnswer == option;
              Color? tileColor;

              if (_submitted) {
                if (isCorrect) {
                  tileColor = Colors.green.withOpacity(0.3);
                } else if (isSelected) {
                  tileColor = Colors.red.withOpacity(0.3);
                }
              }

              return RadioListTile(
                title: Text(option),
                value: option,
                groupValue: _selectedAnswers[index],
                onChanged: (value) {
                  setState(() {
                    _selectedAnswers[index] = value;
                  });
                },
                tileColor: tileColor,
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectiveQuestion(Map<String, dynamic> question, int index) {
    final questionText = question['question'] as String? ?? 'No question text';
    final answer = question['answer'] as String? ?? 'No answer provided';

    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      elevation: 4,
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
            if (_submitted)
              Container(
                padding: const EdgeInsets.all(12.0),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(answer, style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic)),
              ),
          ],
        ),
      ),
    );
  }
}
