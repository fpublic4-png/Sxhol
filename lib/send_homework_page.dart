import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class SendHomeworkPage extends StatefulWidget {
  const SendHomeworkPage({super.key});

  @override
  _SendHomeworkPageState createState() => _SendHomeworkPageState();
}

class _SendHomeworkPageState extends State<SendHomeworkPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _dueDateController = TextEditingController();

  String? _selectedClassSection;
  DateTime? _selectedDueDate;
  String? _teacherId;
  String? _schoolId;

  List<String> _classSections = [];
  bool _isLoading = true;
  Stream<QuerySnapshot>? _homeworkStream;

  String? _filterClassSection;

  @override
  void initState() {
    super.initState();
    _loadTeacherData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  Future<void> _loadTeacherData() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail');
    if (userEmail == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final teacherQuery = await FirebaseFirestore.instance
          .collection('teachers')
          .where('email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (teacherQuery.docs.isNotEmpty) {
        final teacherDoc = teacherQuery.docs.first;
        final teacherData = teacherDoc.data();
        _teacherId = teacherDoc.id;
        _schoolId = teacherData['schoolId'];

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
            _classSections = classSections;
            _homeworkStream = FirebaseFirestore.instance
                .collection('homework')
                .snapshots();
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _selectDueDate(
    BuildContext context, {
    DateTime? initialDate,
    ValueChanged<DateTime>? onDateSelected,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (picked != null && onDateSelected != null) {
      onDateSelected(picked);
    }
  }

  Future<void> _sendHomework() async {
    if (_formKey.currentState?.validate() ?? false) {
      if (_selectedClassSection == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a class.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      final parts = _selectedClassSection!.split('-');
      final className = parts[0];
      final section = parts.length > 1 ? parts[1] : '';

      try {
        await FirebaseFirestore.instance.collection('homework').add({
          'title': _titleController.text.trim(),
          'description': _descriptionController.text.trim(),
          'class': className,
          'section': section,
          'dueDate': _dueDateController.text,
          'teacherId': _teacherId,
          'schoolId': _schoolId, // Add school ID to the homework
          'createdAt': Timestamp.now(),
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Homework sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        _formKey.currentState?.reset();
        _titleController.clear();
        _descriptionController.clear();
        _dueDateController.clear();
        if (mounted) {
          setState(() {
            _selectedClassSection = null;
            _selectedDueDate = null;
          });
        }
        FocusScope.of(context).unfocus();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send homework: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _clearFilters() {
    setState(() {
      _filterClassSection = null;
    });
  }

  Future<void> _deleteHomework(String docId) async {
    try {
      await FirebaseFirestore.instance
          .collection('homework')
          .doc(docId)
          .delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Homework deleted successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting homework: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showEditHomeworkDialog(DocumentSnapshot hwDoc) {
    final data = hwDoc.data() as Map<String, dynamic>?;
    if (data == null) return;

    final editFormKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: data['title']);
    final descController = TextEditingController(text: data['description']);
    final dueDateController = TextEditingController(text: data['dueDate']);
    String? classSection = '${data['class']}-${data['section']}';
    DateTime? dueDate = DateTime.tryParse(data['dueDate']);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Homework'),
          content: Form(
            key: editFormKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTextField(
                    label: 'Title',
                    controller: titleController,
                    hint: 'Enter title',
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    label: 'Description',
                    controller: descController,
                    hint: 'Enter description',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  _buildDropdown(
                    label: 'Class',
                    value: classSection,
                    items: _classSections,
                    hint: 'Select Class',
                    onChanged: (val) => classSection = val,
                    validator: (val) => val == null ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  _buildDateField(
                    label: 'Due Date',
                    controller: dueDateController,
                    onTap: () => _selectDueDate(
                      context,
                      initialDate: dueDate,
                      onDateSelected: (pickedDate) {
                        dueDate = pickedDate;
                        dueDateController.text = DateFormat(
                          'yyyy-MM-dd',
                        ).format(pickedDate);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (editFormKey.currentState?.validate() ?? false) {
                  final parts = classSection!.split('-');
                  try {
                    await hwDoc.reference.update({
                      'title': titleController.text.trim(),
                      'description': descController.text.trim(),
                      'class': parts[0],
                      'section': parts.length > 1 ? parts[1] : '',
                      'dueDate': dueDateController.text,
                    });
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Homework updated successfully!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to update: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FAF6),
      appBar: AppBar(
        title: const Text(
          'Send Homework',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildAssignmentCard(),
                  const SizedBox(height: 32),
                  const Text(
                    'Homework History',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildHistoryFilterCard(),
                  const SizedBox(height: 16),
                  _buildHomeworkHistory(),
                ],
              ),
            ),
    );
  }

  Widget _buildAssignmentCard() {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Assignment Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Fill out the details below to assign homework to a class.',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 24),
            _buildTextField(
              label: 'Homework Title',
              controller: _titleController,
              hint: 'e.g., Algebra Chapter 5 Practice',
            ),
            const SizedBox(height: 16),
            _buildTextField(
              label: 'Description',
              controller: _descriptionController,
              hint: 'Complete exercises 1-10 on page 56.',
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            _buildDropdown(
              label: 'Class & Section',
              value: _selectedClassSection,
              items: _classSections,
              hint: 'Select a class',
              onChanged: (val) => setState(() => _selectedClassSection = val),
              validator: (val) => val == null ? 'Please select a class' : null,
            ),
            const SizedBox(height: 16),
            _buildDateField(
              label: 'Due Date',
              controller: _dueDateController,
              onTap: () => _selectDueDate(
                context,
                initialDate: _selectedDueDate,
                onDateSelected: (date) {
                  setState(() {
                    _selectedDueDate = date;
                    _dueDateController.text = DateFormat(
                      'yyyy-MM-dd',
                    ).format(date);
                  });
                },
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _sendHomework,
                icon: const Icon(Icons.send_outlined, size: 18),
                label: const Text('Send Homework'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryFilterCard() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Filter History",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildDropdown(
            label: 'Class',
            value: _filterClassSection,
            items: _classSections,
            hint: 'All Classes',
            onChanged: (value) => setState(() => _filterClassSection = value),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _clearFilters,
              icon: const Icon(Icons.clear, size: 16),
              label: const Text('Clear Filter'),
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: const Color(0xFFF7F8F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'This field cannot be empty';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    String? value,
    required List<String> items,
    required String hint,
    required ValueChanged<String?> onChanged,
    FormFieldValidator<String>? validator,
  }) {
    final dropdownValue = value != null && items.contains(value) ? value : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: dropdownValue,
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF7F8F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
          ),
          hint: Text(hint),
          items: items
              .map((i) => DropdownMenuItem(value: i, child: Text(i)))
              .toList(),
          onChanged: onChanged,
          validator: validator,
          isExpanded: true,
        ),
      ],
    );
  }

  Widget _buildDateField({
    required String label,
    required TextEditingController controller,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          readOnly: true,
          onTap: onTap,
          decoration: InputDecoration(
            hintText: 'Pick a date',
            prefixIcon: const Icon(
              Icons.calendar_today_outlined,
              color: Colors.grey,
            ),
            filled: true,
            fillColor: const Color(0xFFF7F8F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          validator: (value) => (value == null || value.isEmpty)
              ? 'Please pick a due date'
              : null,
        ),
      ],
    );
  }

  Widget _buildHomeworkHistory() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: StreamBuilder<QuerySnapshot>(
        stream: _homeworkStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.all(48.0),
              child: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                ),
              ),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  "An error occurred: ${snapshot.error}",
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Column(
              children: [
                _buildHistoryTableHeader(),
                const Divider(height: 1),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48.0),
                  child: Center(
                    child: Text(
                      'You have not assigned any homework yet.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
              ],
            );
          }

          var allHomework = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>?;
            return data?['teacherId'] == _teacherId;
          }).toList();

          allHomework.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>?;
            final bData = b.data() as Map<String, dynamic>?;
            final aTimestamp = aData?['createdAt'] as Timestamp?;
            final bTimestamp = bData?['createdAt'] as Timestamp?;
            if (bTimestamp == null) return -1;
            if (aTimestamp == null) return 1;
            return bTimestamp.compareTo(aTimestamp);
          });

          final filteredHomework = allHomework.where((doc) {
            final data = doc.data() as Map<String, dynamic>?;
            final classMatch =
                _filterClassSection == null ||
                '${data?['class']}-${data?['section']}' == _filterClassSection;
            return classMatch;
          }).toList();

          if (filteredHomework.isEmpty) {
            return Column(
              children: [
                _buildHistoryTableHeader(),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48.0),
                  child: Center(
                    child: Text(
                      _filterClassSection == null
                          ? 'You have not assigned any homework yet.'
                          : 'No homework matches the selected filter.',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
              ],
            );
          }

          return Column(
            children: [
              _buildHistoryTableHeader(),
              const Divider(height: 1),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredHomework.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final doc = filteredHomework[index];
                  final hw = doc.data() as Map<String, dynamic>?;
                  final title = hw?['title'] as String? ?? 'N/A';
                  final className = hw?['class'] as String? ?? 'N/A';
                  final section = hw?['section'] as String? ?? '';
                  final dueDate = hw?['dueDate'] as String? ?? 'N/A';

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 4.0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(flex: 3, child: Text(title)),
                        Expanded(
                          flex: 2,
                          child: Center(child: Text('$className-$section')),
                        ),
                        Expanded(flex: 2, child: Center(child: Text(dueDate))),
                        Expanded(
                          flex: 2,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: Colors.blueGrey,
                                  size: 20,
                                ),
                                tooltip: 'Edit',
                                onPressed: () => _showEditHomeworkDialog(doc),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.redAccent,
                                  size: 20,
                                ),
                                tooltip: 'Delete',
                                onPressed: () => _deleteHomework(doc.id),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHistoryTableHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: const [
          Expanded(
            flex: 3,
            child: Text(
              'Title',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.black54,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: Text(
                'Class',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: Text(
                'Due Date',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: Text(
                'Actions',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
