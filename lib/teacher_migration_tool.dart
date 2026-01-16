import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TeacherMigrationTool {
  static Future<void> migrateTeachers(BuildContext context) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    try {
      final teachersSnapshot = await FirebaseFirestore.instance.collection('teachers').get();

      for (final teacherDoc in teachersSnapshot.docs) {
        final teacherData = teacherDoc.data();
        final email = teacherData['email'] as String?;
        final password = teacherData['password'] as String?;

        if (email != null && email.isNotEmpty && password != null && password.isNotEmpty) {
          try {
            // Create auth user
            UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
              email: email,
              password: password,
            );

            // Update Firestore document with UID and remove password
            await teacherDoc.reference.update({
              'uid': userCredential.user!.uid,
              'password': FieldValue.delete(),
            });
          } on FirebaseAuthException catch (e) {
            if (e.code == 'email-already-in-use') {
              // User likely already migrated, just update the doc
              final user = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
              await teacherDoc.reference.update({
                'uid': user.user!.uid,
                'password': FieldValue.delete(),
              });
            } else {
              // Handle other auth errors
            }
          }
        }
      }

      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Teacher migration completed successfully!')),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Teacher migration failed: $e')),
      );
    }
  }
}
