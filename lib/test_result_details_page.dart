import 'package:flutter/material.dart';

class TestResultDetailsPage extends StatelessWidget {
  final String testId;
  final String className;

  const TestResultDetailsPage({
    super.key,
    required this.testId,
    required this.className,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Result Details'),
      ),
      body: Center(
        child: Text('Details for test $testId of class $className'),
      ),
    );
  }
}
