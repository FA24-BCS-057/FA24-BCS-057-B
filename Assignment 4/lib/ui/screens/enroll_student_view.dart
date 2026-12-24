import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/botanical_palette.dart';
import '../../state/registry_providers.dart';
import '../widgets/student_form_body.dart';

/// Screen 5: EnrollStudentView
/// Creates a new student record directly in local SQLite first, enforcing
/// Roll Number and Registration Number uniqueness before queueing cloud sync.
class EnrollStudentView extends ConsumerWidget {
  const EnrollStudentView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: BotanicalPalette.parchmentBg,
      appBar: AppBar(
        title: const Text('Enroll New Student'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: StudentFormBody(
          submitLabel: 'Save Student',
          onCancel: () => Navigator.of(context).pop(),
          onSubmit: (payload) async {
            final created = await ref
                .read(registryControllerProvider.notifier)
                .enrollStudent(
                  name: payload.name,
                  rollNumber: payload.rollNumber,
                  registrationNumber: payload.registrationNumber,
                  email: payload.email,
                  phone: payload.phone,
                  department: payload.department,
                  semester: payload.semester,
                  gender: payload.gender,
                  address: payload.address,
                  notes: payload.notes,
                );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Enrolled ${created.name} (${created.rollNumber}) in local SQLite.',
                ),
              ),
            );
            Navigator.of(context).pop(created);
          },
        ),
      ),
    );
  }
}
