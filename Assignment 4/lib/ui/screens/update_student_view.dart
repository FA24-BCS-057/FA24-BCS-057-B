import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/botanical_palette.dart';
import '../../data/models/student_record.dart';
import '../../state/registry_providers.dart';
import '../widgets/student_form_body.dart';

/// Screen 7: UpdateStudentView
/// Edits an existing student record locally (incrementing revision version
/// and marking sync status pending) then triggers background cloud sync.
class UpdateStudentView extends ConsumerWidget {
  const UpdateStudentView({
    super.key,
    required this.student,
  });

  final StudentRecord student;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: BotanicalPalette.parchmentBg,
      appBar: AppBar(
        title: const Text('Edit Student Record'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: StudentFormBody(
          initialStudent: student,
          submitLabel: 'Save Changes',
          onCancel: () => Navigator.of(context).pop(),
          onSubmit: (payload) async {
            final updated = await ref
                .read(registryControllerProvider.notifier)
                .updateStudent(
                  student,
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
                  'Updated ${updated.name} (v${updated.version}) and queued for sync.',
                ),
              ),
            );
            Navigator.of(context).pop(updated);
          },
        ),
      ),
    );
  }
}
