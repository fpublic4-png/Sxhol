import 'package:flutter/material.dart';
import 'package:myapp/lecture_response_card.dart';

class LectureResponsePage extends StatelessWidget {
  const LectureResponsePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lectures Response'),
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(8.0),
        child: LectureResponseCard(),
      ),
    );
  }
}
