import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../database/clinic_db_helper.dart';
import '../models/patient_model.dart';

class PatientFormScreen extends StatefulWidget {
  final PatientRecord? patient;
  final bool prefillNewForDemo;

  const PatientFormScreen({
    super.key,
    this.patient,
    this.prefillNewForDemo = false,
  });

  bool get isEditing => patient != null;

  @override
  State<PatientFormScreen> createState() => _PatientFormScreenState();
}

class _PatientFormScreenState extends State<PatientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _diagnosisCtrl;
  late final TextEditingController _notesCtrl;

  String _gender = 'Female';
  String _bloodGroup = 'B+';
  String _status = 'Outpatient';
  String? _avatarBase64;
  bool _saving = false;

  final List<String> _bloodGroups = const [
    'A+',
    'A-',
    'B+',
    'B-',
    'O+',
    'O-',
    'AB+',
    'AB-',
  ];
  final List<String> _statuses = const ['Outpatient', 'Follow-Up', 'Critical'];

  @override
  void initState() {
    super.initState();
    if (widget.patient != null) {
      final p = widget.patient!;
      _nameCtrl = TextEditingController(text: p.name);
      _ageCtrl = TextEditingController(text: '${p.age}');
      _phoneCtrl = TextEditingController(text: p.phone);
      _diagnosisCtrl = TextEditingController(text: p.diagnosis);
      _notesCtrl = TextEditingController(text: p.notes);
      _gender = p.gender;
      _bloodGroup = p.bloodGroup;
      _status = p.status;
      _avatarBase64 = p.avatarBase64;
    } else if (widget.prefillNewForDemo) {
      _nameCtrl = TextEditingController(text: 'Sana Javed');
      _ageCtrl = TextEditingController(text: '29');
      _phoneCtrl = TextEditingController(text: '+92 345 6129804');
      _diagnosisCtrl = TextEditingController(text: 'Migraine & Iron Deficiency');
      _notesCtrl = TextEditingController(
        text: 'CBC & Serum Ferritin ordered. Advised hydration and follow-up in 2 weeks.',
      );
      _gender = 'Female';
      _bloodGroup = 'O+';
      _status = 'Follow-Up';
    } else {
      _nameCtrl = TextEditingController();
      _ageCtrl = TextEditingController();
      _phoneCtrl = TextEditingController();
      _diagnosisCtrl = TextEditingController();
      _notesCtrl = TextEditingController();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _phoneCtrl.dispose();
    _diagnosisCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPatientPhoto() async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 480,
      imageQuality: 80,
    );
    if (xfile != null) {
      final bytes = await xfile.readAsBytes();
      setState(() => _avatarBase64 = base64Encode(bytes));
    }
  }

  Future<void> _savePatient() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final record = PatientRecord(
      id: widget.patient?.id,
      name: _nameCtrl.text.trim(),
      age: int.parse(_ageCtrl.text.trim()),
      gender: _gender,
      bloodGroup: _bloodGroup,
      phone: _phoneCtrl.text.trim(),
      diagnosis: _diagnosisCtrl.text.trim(),
      status: _status,
      notes: _notesCtrl.text.trim(),
      lastVisit: widget.patient?.lastVisit ?? '31 Oct 2026',
      avatarBase64: _avatarBase64,
    );

    if (widget.isEditing) {
      await ClinicDbHelper.instance.updatePatient(record);
    } else {
      await ClinicDbHelper.instance.insertPatient(record);
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.isEditing;
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0284C7),
        foregroundColor: Colors.white,
        title: Text(
          isEdit ? 'Edit Patient Record' : 'Register New Patient',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Patient Photo Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _pickPatientPhoto,
                      child: CircleAvatar(
                        radius: 34,
                        backgroundColor: const Color(0xFFE0F2FE),
                        backgroundImage: _avatarBase64 != null
                            ? MemoryImage(base64Decode(_avatarBase64!))
                            : null,
                        child: _avatarBase64 == null
                            ? const Icon(
                                Icons.add_a_photo_rounded,
                                color: Color(0xFF0284C7),
                                size: 26,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEdit
                                ? 'Updating Patient ID #PT-0${widget.patient!.id}'
                                : 'Patient Identification Photo',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Tap icon to attach patient photo for offline SQLite chart',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Clinical Form Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'Patient Full Name',
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _ageCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Age',
                              prefixIcon: const Icon(Icons.calendar_today_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            validator: (v) => int.tryParse(v ?? '') == null
                                ? 'Valid age'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _bloodGroup,
                            decoration: InputDecoration(
                              labelText: 'Blood Group',
                              prefixIcon: const Icon(
                                Icons.bloodtype_outlined,
                                color: Color(0xFFE11D48),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            items: _bloodGroups
                                .map((b) =>
                                    DropdownMenuItem(value: b, child: Text(b)))
                                .toList(),
                            onChanged: (v) => setState(() => _bloodGroup = v!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _gender,
                            decoration: InputDecoration(
                              labelText: 'Gender',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            items: const ['Female', 'Male']
                                .map((g) =>
                                    DropdownMenuItem(value: g, child: Text(g)))
                                .toList(),
                            onChanged: (v) => setState(() => _gender = v!),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _status,
                            decoration: InputDecoration(
                              labelText: 'Triage Status',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            items: _statuses
                                .map((s) =>
                                    DropdownMenuItem(value: s, child: Text(s)))
                                .toList(),
                            onChanged: (v) => setState(() => _status = v!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Contact Phone Number',
                        prefixIcon: const Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _diagnosisCtrl,
                      decoration: InputDecoration(
                        labelText: 'Primary Diagnosis / Condition',
                        prefixIcon:
                            const Icon(Icons.medical_information_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Clinical Notes & Treatment Plan',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isEdit ? const Color(0xFF0D9488) : const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _saving ? null : _savePatient,
                  icon: Icon(
                    isEdit ? Icons.check_circle_outline : Icons.person_add_alt_1,
                  ),
                  label: Text(
                    isEdit ? 'Save Updated Patient Record' : 'Save Patient Record',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
