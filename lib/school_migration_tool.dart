import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SchoolMigrationTool {
  static Future<void> migrateToSchoolBasedData(BuildContext context) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    const defaultSchoolId = 'sailearn_default_school';
    const defaultSchoolName = 'SaiLearn School';

    try {
      final WriteBatch batch = FirebaseFirestore.instance.batch();

      // 1. Create the default school document
      final schoolDocRef = FirebaseFirestore.instance.collection('schools').doc(defaultSchoolId);
      batch.set(schoolDocRef, {
        'schoolId': defaultSchoolId,
        'schoolName': defaultSchoolName,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 2. List of collections to migrate
      final collections = [
        'students',
        'teachers',
        'lectures',
        'tests',
        'student_quiz_submissions',
        'notifications',
        'pyqs',
        'study_materials',
        'attendance',
      ];

      // 3. Iterate over collections and update documents
      for (final collectionName in collections) {
        final snapshot = await FirebaseFirestore.instance.collection(collectionName).get();
        for (final doc in snapshot.docs) {
          batch.update(doc.reference, {'schoolId': defaultSchoolId});
        }
      }

      // 4. Commit the batch
      await batch.commit();

      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Migration successful! All data has been associated with the default school.')),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Migration failed: $e')),
      );
    }
  }
}
