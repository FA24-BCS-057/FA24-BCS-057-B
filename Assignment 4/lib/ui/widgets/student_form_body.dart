import 'package:flutter/material.dart';
import '../../core/constants/academic_constants.dart';
import '../../core/theme/botanical_palette.dart';
import '../../data/models/student_record.dart';

/// Form payload returned by [StudentFormBody].
class StudentFormPayload {
  const StudentFormPayload({
    required this.name,
    required this.rollNumber,
    required this.registrationNumber,
    required this.email,
    required this.phone,
    required this.department,
    required this.semester,
    this.gender,
    this.address,
    this.notes,
  });

  final String name;
  final String rollNumber;
  final String registrationNumber;
  final String email;
  final String phone;
  final String department;
  final int semester;
  final String? gender;
  final String? address;
  final String? notes;
}

/// Shared validated student enrollment/edit form with Botanical Heritage styling,
/// explicit duplicate Roll/Reg error display, and Save & Cancel controls.
class StudentFormBody extends StatefulWidget {
  const StudentFormBody({
    super.key,
    this.initialStudent,
    required this.submitLabel,
    required this.onSubmit,
    required this.onCancel,
  });

  final StudentRecord? initialStudent;
  final String submitLabel;
  final Future<void> Function(StudentFormPayload payload) onSubmit;
  final VoidCallback onCancel;

  @override
  State<StudentFormBody> createState() => _StudentFormBodyState();
}

class _StudentFormBodyState extends State<StudentFormBody> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _rollCtrl;
  late final TextEditingController _regCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _notesCtrl;

  late String _department;
  late int _semester;
  String? _gender;

  bool _submitting = false;
  String? _rollDuplicateError;
  String? _regDuplicateError;
  String? _generalError;

  @override
  void initState() {
    super.initState();
    final s = widget.initialStudent;
    _nameCtrl = TextEditingController(text: s?.name ?? '');
    _rollCtrl = TextEditingController(text: s?.rollNumber ?? '');
    _regCtrl = TextEditingController(text: s?.registrationNumber ?? '');
    _emailCtrl = TextEditingController(text: s?.email ?? '');
    _phoneCtrl = TextEditingController(text: s?.phone ?? '');
    _addressCtrl = TextEditingController(text: s?.address ?? '');
    _notesCtrl = TextEditingController(text: s?.notes ?? '');

    _department = (s != null && AcademicConstants.departments.contains(s.department))
        ? s.department
        : AcademicConstants.departments.first;
    _semester = s?.semester ?? 1;
    _gender = s?.gender;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _rollCtrl.dispose();
    _regCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    setState(() {
      _rollDuplicateError = null;
      _regDuplicateError = null;
      _generalError = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _submitting = true);
    try {
      await widget.onSubmit(
        StudentFormPayload(
          name: _nameCtrl.text.trim(),
          rollNumber: _rollCtrl.text.trim(),
          registrationNumber: _regCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          department: _department,
          semester: _semester,
          gender: _gender,
          address: _addressCtrl.text.trim(),
          notes: _notesCtrl.text.trim(),
        ),
      );
    } on DuplicateStudentException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.field == 'roll_number') {
          _rollDuplicateError = e.message;
        } else if (e.field == 'registration_number') {
          _regDuplicateError = e.message;
        } else {
          _generalError = e.message;
        }
      });
      _formKey.currentState?.validate();
    } catch (e) {
      if (!mounted) return;
      setState(() => _generalError = e.toString());
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    final phoneRegex = RegExp(r'^[0-9+\-\s()]{7,20}$');

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (_generalError != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: BotanicalPalette.syncFailedBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: BotanicalPalette.syncFailed.withOpacity(0.4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: BotanicalPalette.syncFailed,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _generalError!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: BotanicalPalette.syncFailed,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          _FormSectionCard(
            title: 'Academic Identity',
            subtitle: 'Roll and Registration numbers are enforced unique locally.',
            icon: Icons.badge_outlined,
            children: [
              TextFormField(
                key: const Key('field_full_name'),
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full Name *',
                  hintText: 'e.g. Samiya Tariq',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (value) {
                  final v = (value ?? '').trim();
                  if (v.isEmpty) return 'Full name is required.';
                  if (v.length < 2) return 'Enter at least 2 characters.';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('field_roll_number'),
                controller: _rollCtrl,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) {
                  if (_rollDuplicateError != null) {
                    setState(() => _rollDuplicateError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Roll Number *',
                  hintText: 'e.g. FA24-BCS-057',
                  prefixIcon: const Icon(Icons.tag_rounded),
                  errorText: _rollDuplicateError,
                ),
                validator: (value) {
                  if (_rollDuplicateError != null) return _rollDuplicateError;
                  final v = (value ?? '').trim();
                  if (v.isEmpty) return 'Roll number is required.';
                  if (v.length < 3) return 'Roll number is too short.';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('field_registration_number'),
                controller: _regCtrl,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) {
                  if (_regDuplicateError != null) {
                    setState(() => _regDuplicateError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Registration Number *',
                  hintText: 'e.g. REG-2024-0571',
                  prefixIcon: const Icon(Icons.confirmation_number_outlined),
                  errorText: _regDuplicateError,
                ),
                validator: (value) {
                  if (_regDuplicateError != null) return _regDuplicateError;
                  final v = (value ?? '').trim();
                  if (v.isEmpty) return 'Registration number is required.';
                  if (v.length < 3) return 'Registration number is too short.';
                  return null;
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _FormSectionCard(
            title: 'Academic Placement',
            subtitle: 'Assign faculty department and active semester.',
            icon: Icons.school_outlined,
            children: [
              DropdownButtonFormField<String>(
                key: const Key('field_department'),
                value: _department,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Department *',
                  prefixIcon: Icon(Icons.account_balance_outlined),
                ),
                items: AcademicConstants.departments
                    .map(
                      (dept) => DropdownMenuItem(
                        value: dept,
                        child: Text(dept, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _department = value);
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                key: const Key('field_semester'),
                value: _semester,
                decoration: const InputDecoration(
                  labelText: 'Semester *',
                  prefixIcon: Icon(Icons.layers_outlined),
                ),
                items: AcademicConstants.semesters
                    .map(
                      (sem) => DropdownMenuItem(
                        value: sem,
                        child: Text('Semester $sem'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _semester = value);
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: const Key('field_gender'),
                value: _gender,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Gender (Optional)',
                  prefixIcon: Icon(Icons.wc_rounded),
                ),
                items: [
                  const DropdownMenuItem<String>(
                    value: null,
                    child: Text('Not specified'),
                  ),
                  ...AcademicConstants.genders.map(
                    (g) => DropdownMenuItem<String>(
                      value: g,
                      child: Text(g),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _gender = value),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _FormSectionCard(
            title: 'Contact & Dossier Notes',
            subtitle: 'Saved immediately to local SQLite and queued for cloud sync.',
            icon: Icons.contact_mail_outlined,
            children: [
              TextFormField(
                key: const Key('field_email'),
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Address *',
                  hintText: 'student@university.edu.pk',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (value) {
                  final v = (value ?? '').trim();
                  if (v.isEmpty) return 'Email address is required.';
                  if (!emailRegex.hasMatch(v)) {
                    return 'Enter a valid email address.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('field_phone'),
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number *',
                  hintText: '+92 300 1234567',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (value) {
                  final v = (value ?? '').trim();
                  if (v.isEmpty) return 'Phone number is required.';
                  if (!phoneRegex.hasMatch(v)) {
                    return 'Enter a valid phone number (7–20 digits).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('field_address'),
                controller: _addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Residential Address (Optional)',
                  hintText: 'Street, City, Campus Hostel',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('field_notes'),
                controller: _notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Additional Info / Academic Notes (Optional)',
                  hintText: 'Advisor notes, scholarship status, honors...',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('btn_cancel_student'),
                  onPressed: _submitting ? null : widget.onCancel,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  key: const Key('btn_save_student'),
                  onPressed: _submitting ? null : _handleSave,
                  icon: _submitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded, size: 18),
                  label: Text(_submitting ? 'Saving...' : widget.submitLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FormSectionCard extends StatelessWidget {
  const _FormSectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.children,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: BotanicalPalette.sagePanel,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: BotanicalPalette.pinePrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}
