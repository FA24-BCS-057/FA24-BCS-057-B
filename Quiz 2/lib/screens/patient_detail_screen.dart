import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../database/clinic_db_helper.dart';
import '../models/patient_model.dart';
import 'patient_form_screen.dart';

class PatientDetailScreen extends StatefulWidget {
  final PatientRecord patient;

  const PatientDetailScreen({super.key, required this.patient});

  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> {
  late PatientRecord _patient;
  List<PatientAttachment> _attachments = [];
  bool _loadingFiles = true;

  @override
  void initState() {
    super.initState();
    _patient = widget.patient;
    _loadAttachments();
  }

  Future<void> _loadAttachments() async {
    final files =
        await ClinicDbHelper.instance.getFilesForPatient(_patient.id ?? 1);
    if (!mounted) return;
    setState(() {
      _attachments = files;
      _loadingFiles = false;
    });
  }

  Future<void> _uploadMedicalImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
      imageQuality: 85,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final kb = (bytes.length / 1024).toStringAsFixed(0);

    await ClinicDbHelper.instance.addAttachment(
      PatientAttachment(
        patientId: _patient.id ?? 1,
        fileName: picked.name,
        fileType: 'Image',
        category: 'X-Ray / Scan',
        sizeLabel: '$kb KB',
        uploadedDate: 'Just now',
        base64Data: base64Encode(bytes),
      ),
    );
    await _loadAttachments();
  }

  Future<void> _uploadDocumentFile() async {
    final result = await FilePicker.pickFiles(
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'png', 'jpg', 'jpeg', 'txt'],
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final isImg = ['png', 'jpg', 'jpeg']
        .contains((file.extension ?? '').toLowerCase());
    final kb = ((file.size) / 1024).toStringAsFixed(0);

    await ClinicDbHelper.instance.addAttachment(
      PatientAttachment(
        patientId: _patient.id ?? 1,
        fileName: file.name,
        fileType: isImg ? 'Image' : 'Document',
        category: isImg ? 'X-Ray / Scan' : 'Lab Report',
        sizeLabel: '$kb KB',
        uploadedDate: 'Just now',
        base64Data: file.bytes != null ? base64Encode(file.bytes!) : null,
      ),
    );
    await _loadAttachments();
  }

  Future<void> _removeFile(PatientAttachment item) async {
    if (item.id == null) return;
    await ClinicDbHelper.instance.deleteAttachment(item.id!);
    await _loadAttachments();
  }

  Future<void> _editPatient() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PatientFormScreen(patient: _patient)),
    );
    if (changed == true) {
      final list = await ClinicDbHelper.instance.getAllPatients();
      final refreshed = list.firstWhere(
        (p) => p.id == _patient.id,
        orElse: () => _patient,
      );
      setState(() => _patient = refreshed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0284C7),
        foregroundColor: Colors.white,
        title: const Text(
          'Patient File & Medical Records',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: 'Edit Patient',
            onPressed: _editPatient,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Patient Summary Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0369A1), Color(0xFF0D9488)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        child: Text(
                          _patient.name[0].toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _patient.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${_patient.age} yrs • ${_patient.gender} • Blood ${_patient.bloodGroup}',
                              style: const TextStyle(
                                color: Color(0xFFE0F2FE),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.22),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _patient.status,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Diagnosis: ${_patient.diagnosis}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _patient.notes,
                          style: const TextStyle(
                            color: Color(0xFFE0F2FE),
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Medical Imaging & ECG Live Preview Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.monitor_heart_rounded,
                            color: Color(0xFF34D399),
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Diagnostic Scan & Telemetry Preview',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'HR 84 BPM',
                        style: TextStyle(
                          color: Color(0xFF34D399),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 68,
                    width: double.infinity,
                    child: CustomPaint(painter: _EcgWaveformPainter()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Upload & File Management Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Patient Documents & Images (${_attachments.length})',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _uploadDocumentFile,
                    icon: const Icon(Icons.upload_file_rounded, size: 18),
                    label: const Text(
                      'Upload Report',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _uploadMedicalImage,
                    icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                    label: const Text(
                      'Upload Scan/Img',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (_loadingFiles)
              const Center(child: CircularProgressIndicator())
            else if (_attachments.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Text(
                  'No documents or medical images uploaded yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              )
            else
              ..._attachments.map(_buildAttachmentTile),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentTile(PatientAttachment item) {
    final isImage = item.fileType == 'Image';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isImage ? const Color(0xFFCCFBF1) : const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular(12),
              image: (item.base64Data != null && isImage)
                  ? DecorationImage(
                      image: MemoryImage(base64Decode(item.base64Data!)),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: (item.base64Data == null || !isImage)
                ? Icon(
                    isImage
                        ? Icons.biotech_outlined
                        : Icons.picture_as_pdf_rounded,
                    color: isImage
                        ? const Color(0xFF0D9488)
                        : const Color(0xFF0284C7),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.fileName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.category} • ${item.sizeLabel} • ${item.uploadedDate}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove File',
            onPressed: () => _removeFile(item),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFE11D48),
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _EcgWaveformPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 22) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 18) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final line = Paint()
      ..color = const Color(0xFF34D399)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;

    final path = Path();
    final mid = size.height * 0.58;
    path.moveTo(0, mid);
    double x = 0;
    while (x < size.width - 70) {
      path.lineTo(x + 18, mid);
      path.lineTo(x + 24, mid - 6);
      path.lineTo(x + 30, mid);
      path.lineTo(x + 35, mid + 7);
      path.lineTo(x + 41, mid - 28);
      path.lineTo(x + 47, mid + 14);
      path.lineTo(x + 53, mid);
      path.lineTo(x + 62, mid - 8);
      path.lineTo(x + 72, mid);
      x += 82;
    }
    path.lineTo(size.width, mid);
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
