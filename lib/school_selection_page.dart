import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;
import 'package:myapp/login_page.dart'; // Import the login page

class SchoolSelectionPage extends StatefulWidget {
  const SchoolSelectionPage({super.key});

  @override
  State<SchoolSelectionPage> createState() => _SchoolSelectionPageState();
}

class _SchoolSelectionPageState extends State<SchoolSelectionPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  bool _needsMigration = false;
  bool _isMigrating = false;
  String _migrationStatus = '';
  String? _schoolIdForMigration;
  String? _schoolNameForMigration;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
    _checkForMigration();
  }

  // This function checks if there are any users with a missing schoolId.
  // It now fetches all documents and checks them in the app, because Firestore's
  // `isNull` query does not find documents where the field is missing entirely.
  Future<void> _checkForMigration() async {
    developer.log("Checking for migration...");
    try {
      final schoolsQuery = await FirebaseFirestore.instance.collection('schools').get();
      developer.log("Found ${schoolsQuery.docs.length} schools.");

      if (schoolsQuery.docs.length == 1) {
        final schoolDoc = schoolsQuery.docs.first;
        final schoolId = schoolDoc.id;
        bool migrationIsNeeded = false;

        // Check Admins
        final admins = await FirebaseFirestore.instance.collection('admins').get();
        if (admins.docs.any((doc) => doc.data()['schoolId'] == null)) {
          migrationIsNeeded = true;
          developer.log("Found admins that need migration.");
        }

        // Check Teachers
        if (!migrationIsNeeded) {
          final teachers = await FirebaseFirestore.instance.collection('teachers').get();
          if (teachers.docs.any((doc) => doc.data()['schoolId'] == null)) {
            migrationIsNeeded = true;
            developer.log("Found teachers that need migration.");
          }
        }

        // Check Students
        if (!migrationIsNeeded) {
          final students = await FirebaseFirestore.instance.collection('students').get();
          if (students.docs.any((doc) => doc.data()['schoolId'] == null)) {
            migrationIsNeeded = true;
            developer.log("Found students that need migration.");
          }
        }

        if (migrationIsNeeded) {
          setState(() {
            _needsMigration = true;
            _schoolIdForMigration = schoolId;
            _schoolNameForMigration = schoolDoc.data()['name'] ?? 'Unnamed School';
            _migrationStatus = 'Data migration needed to link users to school: $_schoolNameForMigration';
            developer.log("Migration needed. Updating UI.");
          });
        } else {
          developer.log("No users found needing migration.");
        }
      } else {
         developer.log("Migration check skipped: Found ${schoolsQuery.docs.length} schools (expected 1).");
      }
    } catch (e, s) {
      developer.log("Error checking for migration: $e", error: e, stackTrace: s);
      if(mounted) {
        setState(() {
          _migrationStatus = "Error checking for migration. See logs for details.";
        });
      }
    }
  }

  // This function now gets all users and updates only those missing a schoolId.
  Future<void> _migrateData() async {
    if (_schoolIdForMigration == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot migrate without a valid school ID.')),
      );
      return;
    }

    setState(() {
      _isMigrating = true;
      _migrationStatus = 'Starting migration... Do not close the app.';
    });

    try {
      final writeBatch = FirebaseFirestore.instance.batch();
      int updatedCount = 0;

      // Migrate Admins
      setState(() { _migrationStatus = 'Processing admins...'; });
      final admins = await FirebaseFirestore.instance.collection('admins').get();
      for (var doc in admins.docs) {
        if (doc.data()['schoolId'] == null) {
          writeBatch.update(doc.reference, {'schoolId': _schoolIdForMigration});
          updatedCount++;
        }
      }

      // Migrate Teachers
      setState(() { _migrationStatus = 'Processing teachers...'; });
      final teachers = await FirebaseFirestore.instance.collection('teachers').get();
      for (var doc in teachers.docs) {
        if (doc.data()['schoolId'] == null) {
          writeBatch.update(doc.reference, {'schoolId': _schoolIdForMigration});
          updatedCount++;
        }
      }

      // Migrate Students
      setState(() { _migrationStatus = 'Processing students...'; });
      final students = await FirebaseFirestore.instance.collection('students').get();
      for (var doc in students.docs) {
        if (doc.data()['schoolId'] == null) {
          writeBatch.update(doc.reference, {'schoolId': _schoolIdForMigration});
          updatedCount++;
        }
      }

      if(updatedCount > 0) {
        setState(() { _migrationStatus = 'Committing $updatedCount updates...'; });
        await writeBatch.commit();
      }

      setState(() {
        _migrationStatus = 'Migration successful! $updatedCount users are now associated with $_schoolNameForMigration.\nYou can now log in normally.';
        _needsMigration = false; // Hide the button after successful migration
      });

    } catch (e, s) {
      developer.log('An error occurred during migration: $e', error: e, stackTrace: s);
      if(mounted) {
        setState(() {
          _migrationStatus = 'An error occurred during migration: $e';
        });
      }
    } finally {
      if(mounted) {
        setState(() {
          _isMigrating = false;
        });
      }
    }
  }


  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _selectSchool(String schoolId, String schoolName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedSchoolId', schoolId);
    await prefs.setString('selectedSchoolName', schoolName);

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchBar(),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('schools').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text('No schools available.', style: TextStyle(fontSize: 16, color: Colors.grey)),
                    );
                  }

                  final filteredDocs = snapshot.data!.docs.where((doc) {
                    final schoolName = doc['name'].toString().toLowerCase();
                    return schoolName.contains(_searchQuery.toLowerCase());
                  }).toList();

                  if (filteredDocs.isEmpty) {
                    return const Center(
                      child: Text('No schools match your search.', style: TextStyle(fontSize: 16, color: Colors.grey)),
                    );
                  }

                  return ListView.builder(
                    itemCount: filteredDocs.length,
                    padding: const EdgeInsets.all(16.0),
                    itemBuilder: (context, index) {
                      final school = filteredDocs[index];
                      final schoolName = school['name'];

                      return Card(
                        elevation: 4,
                        margin: const EdgeInsets.symmetric(vertical: 8.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 24.0),
                          title: Text(
                            schoolName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, color: Colors.green),
                          onTap: () => _selectSchool(school.id, schoolName),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
             if (_needsMigration)
              _buildMigrationSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildMigrationSection() {
    return Container(
        padding: const EdgeInsets.all(16.0),
        color: Colors.amber[100],
        child: Column(
            children: [
                const Icon(Icons.info_outline, color: Colors.amber, size: 30),
                const SizedBox(height: 8),
                Text(_migrationStatus, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                if (_isMigrating)
                    const CircularProgressIndicator()
                else
                    ElevatedButton(
                        onPressed: _migrateData,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                        child: const Text('Migrate Data'),
                    ),
            ],
        ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 16.0),
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.green,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30.0),
          bottomRight: Radius.circular(30.0),
        ),
      ),
      child: Column(
        children: [
          const Icon(Icons.school, color: Colors.white, size: 60),
          const SizedBox(height: 16),
          const Text(
            'Welcome to Sailearn',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Please select your school to begin',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search for your school...',
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30.0),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30.0),
            borderSide: const BorderSide(color: Colors.green, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 16.0),
        ),
      ),
    );
  }
}
