import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MigrationTool {
  static Future<void> migrateStudents(BuildContext context) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    try {
      final studentsSnapshot = await FirebaseFirestore.instance.collection('students').get();

      for (final studentDoc in studentsSnapshot.docs) {
        final studentData = studentDoc.data();
        final email = studentData['email'] as String?;
        final password = studentData['password'] as String?;

        if (email != null && email.isNotEmpty && password != null && password.isNotEmpty) {
          try {
            // Create auth user
            UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
              email: email,
              password: password,
            );

            // Update Firestore document with UID and remove password
            await studentDoc.reference.update({
              'uid': userCredential.user!.uid,
              'password': FieldValue.delete(),
            });
          } on FirebaseAuthException catch (e) {
            if (e.code == 'email-already-in-use') {
              // User likely already migrated, just update the doc
              final user = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
              await studentDoc.reference.update({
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
        const SnackBar(content: Text('Student migration completed successfully!')),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Student migration failed: $e')),
      );
    }
  }
}
