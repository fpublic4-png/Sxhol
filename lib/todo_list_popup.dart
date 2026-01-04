import 'package:flutter/material.dart';

class TodoListPopup extends StatefulWidget {
  final VoidCallback onClose;

  const TodoListPopup({Key? key, required this.onClose}) : super(key: key);

  @override
  State<TodoListPopup> createState() => _TodoListPopupState();
}

class _TodoListPopupState extends State<TodoListPopup> with SingleTickerProviderStateMixin {
  bool _isChecked1 = false;
  bool _isChecked2 = false;
  bool _isChecked3 = false;
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;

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
      child: Material(
        elevation: 4.0,
        child: Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(16),
            ),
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
              CheckboxListTile(
                title: const Text('Complete Math Homework'),
                value: _isChecked1,
                onChanged: (bool? value) {
                  setState(() {
                    _isChecked1 = value!;
                  });
                },
                secondary: const Icon(Icons.assignment),
              ),
              CheckboxListTile(
                title: const Text('Read Chapter 3 of Physics'),
                value: _isChecked2,
                onChanged: (bool? value) {
                  setState(() {
                    _isChecked2 = value!;
                  });
                },
                secondary: const Icon(Icons.book),
              ),
              CheckboxListTile(
                title: const Text('Prepare for Chemistry Test'),
                value: _isChecked3,
                onChanged: (bool? value) {
                  setState(() {
                    _isChecked3 = value!;
                  });
                },
                secondary: const Icon(Icons.science),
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
