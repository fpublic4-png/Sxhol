import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ManageSchoolsPage extends StatefulWidget {
  const ManageSchoolsPage({super.key});

  @override
  State<ManageSchoolsPage> createState() => _ManageSchoolsPageState();
}

class _ManageSchoolsPageState extends State<ManageSchoolsPage> {
  final _formKey = GlobalKey<FormState>();
  final _schoolNameController = TextEditingController();
  final _schoolIdController = TextEditingController();

  void _addSchool() {
    if (_formKey.currentState!.validate()) {
      FirebaseFirestore.instance.collection('schools').add({
        'name': _schoolNameController.text,
        'schoolId': _schoolIdController.text,
      });
      _schoolNameController.clear();
      _schoolIdController.clear();
      Navigator.of(context).pop();
    }
  }

  void _showAddSchoolDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New School'),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _schoolNameController,
                decoration: const InputDecoration(labelText: 'School Name'),
                validator: (value) =>
                    value!.isEmpty ? 'Please enter a name' : null,
              ),
              TextFormField(
                controller: _schoolIdController,
                decoration: const InputDecoration(labelText: 'School ID'),
                validator: (value) =>
                    value!.isEmpty ? 'Please enter a unique ID' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          ElevatedButton(onPressed: _addSchool, child: const Text('Add School')),
        ],
      ),
    );
  }

  void _deleteSchool(String docId) {
    FirebaseFirestore.instance.collection('schools').doc(docId).delete();
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Schools'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('schools').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Something went wrong'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final school = doc.data() as Map<String, dynamic>;

              return ListTile(
                title: Text(school['name'] ?? 'N/A'),
                subtitle: Text('ID: ${school['schoolId'] ?? 'N/A'}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteSchool(doc.id),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddSchoolDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
