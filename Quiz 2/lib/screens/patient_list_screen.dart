import 'dart:convert';
import 'package:flutter/material.dart';

import '../database/clinic_db_helper.dart';
import '../models/patient_model.dart';
import 'patient_detail_screen.dart';
import 'patient_form_screen.dart';

class PatientListScreen extends StatefulWidget {
  final bool showDeleteDialogOnInit;

  const PatientListScreen({super.key, this.showDeleteDialogOnInit = false});

  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends State<PatientListScreen> {
  List<PatientRecord> _patients = [];
  int _totalFiles = 0;
  bool _loading = true;
  String _searchText = '';
  String _selectedTriage = 'All';

  final List<String> _triageTabs = const [
    'All',
    'Critical',
    'Follow-Up',
    'Outpatient',
  ];

  @override
  void initState() {
    super.initState();
    _reloadClinicData();
  }

  Future<void> _reloadClinicData() async {
    final patients = await ClinicDbHelper.instance.getAllPatients();
    final fileCount = await ClinicDbHelper.instance.getTotalFilesCount();
    if (!mounted) return;
    setState(() {
      _patients = patients;
      _totalFiles = fileCount;
      _loading = false;
    });

    if (widget.showDeleteDialogOnInit && _patients.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _confirmDeletePatient(_patients.first);
      });
    }
  }

  List<PatientRecord> get _filteredPatients {
    return _patients.where((p) {
      final matchTab =
          _selectedTriage == 'All' || p.status == _selectedTriage;
      final q = _searchText.trim().toLowerCase();
      final matchSearch = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.diagnosis.toLowerCase().contains(q) ||
          p.bloodGroup.toLowerCase().contains(q);
      return matchTab && matchSearch;
    }).toList();
  }

  Future<void> _openAddPatient() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const PatientFormScreen()),
    );
    if (added == true) await _reloadClinicData();
  }

  Future<void> _openEditPatient(PatientRecord p) async {
    final edited = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PatientFormScreen(patient: p)),
    );
    if (edited == true) await _reloadClinicData();
  }

  Future<void> _openPatientDetail(PatientRecord p) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PatientDetailScreen(patient: p)),
    );
    await _reloadClinicData();
  }

  Future<void> _confirmDeletePatient(PatientRecord p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.person_remove_rounded, color: Color(0xFFE11D48)),
            SizedBox(width: 8),
            Text(
              'Discharge & Delete?',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ],
        ),
        content: Text(
          'Delete patient record for "${p.name}" (${p.diagnosis}) and all '
          'associated clinical documents from offline SQLite storage?',
          style: const TextStyle(height: 1.45, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Patient'),
          ),
        ],
      ),
    );

    if (ok == true && p.id != null) {
      await ClinicDbHelper.instance.deletePatient(p.id!);
      await _reloadClinicData();
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Critical':
        return const Color(0xFFE11D48);
      case 'Follow-Up':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF0D9488);
    }
  }

  @override
  Widget build(BuildContext context) {
    final criticalCount =
        _patients.where((p) => p.status == 'Critical').length;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: SafeArea(
        child: Column(
          children: [
            // Clinical Portal Header
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0369A1), Color(0xFF0284C7), Color(0xFF0D9488)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0284C7).withOpacity(0.24),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Dr. Samiya • MediCare+',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Offline SQLite Patient & Medical File Manager',
                            style: TextStyle(
                              color: Color(0xFFE0F2FE),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.medical_services_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _metricBox('Patients', '${_patients.length}'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _metricBox('Critical', '$criticalCount'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _metricBox('Files/Scans', '$_totalFiles'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Search Input
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                onChanged: (v) => setState(() => _searchText = v),
                decoration: InputDecoration(
                  hintText: 'Search patients, diagnosis, blood group...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Triage Filter Tabs
            SizedBox(
              height: 38,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _triageTabs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, idx) {
                  final tab = _triageTabs[idx];
                  final active = _selectedTriage == tab;
                  return ChoiceChip(
                    label: Text(
                      tab,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : const Color(0xFF334155),
                      ),
                    ),
                    selected: active,
                    selectedColor: const Color(0xFF0284C7),
                    backgroundColor: Colors.white,
                    onSelected: (_) => setState(() => _selectedTriage = tab),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // Patient Cards List
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredPatients.isEmpty
                      ? const Center(
                          child: Text('No patient records match your filter.'),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                          itemCount: _filteredPatients.length,
                          itemBuilder: (ctx, i) =>
                              _buildPatientCard(_filteredPatients[i]),
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0284C7),
        foregroundColor: Colors.white,
        onPressed: _openAddPatient,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text(
          'Add Patient',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  Widget _metricBox(String label, String val) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            val,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFE0F2FE),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientCard(PatientRecord p) {
    final badgeCol = _statusColor(p.status);
    return GestureDetector(
      onTap: () => _openPatientDetail(p),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: const Color(0xFFE0F2FE),
                  backgroundImage: p.avatarBase64 != null
                      ? MemoryImage(base64Decode(p.avatarBase64!))
                      : null,
                  child: p.avatarBase64 == null
                      ? Text(
                          p.name[0].toUpperCase(),
                          style: const TextStyle(
                            color: Color(0xFF0369A1),
                            fontWeight: FontWeight.w900,
                            fontSize: 19,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${p.age} yrs • ${p.gender} • Visit: ${p.lastVisit}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeCol.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    p.status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: badgeCol,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.medical_information_rounded,
                    size: 16,
                    color: Color(0xFF0284C7),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      p.diagnosis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE4E6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      p.bloodGroup,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFE11D48),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: const Color(0xFF0D9488),
                  ),
                  onPressed: () => _openPatientDetail(p),
                  icon: const Icon(Icons.folder_copy_outlined, size: 16),
                  label: const Text(
                    'Files & Chart',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _openEditPatient(p),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 19,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _confirmDeletePatient(p),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 19,
                        color: Color(0xFFE11D48),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
