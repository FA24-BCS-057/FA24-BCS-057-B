class PatientAttachment {
  final int? id;
  final int patientId;
  final String fileName;
  final String fileType; // 'Image' or 'Document'
  final String category; // 'X-Ray / Scan', 'Lab Report', 'Prescription'
  final String sizeLabel;
  final String uploadedDate;
  final String? base64Data;

  const PatientAttachment({
    this.id,
    required this.patientId,
    required this.fileName,
    required this.fileType,
    required this.category,
    required this.sizeLabel,
    required this.uploadedDate,
    this.base64Data,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'patientId': patientId,
      'fileName': fileName,
      'fileType': fileType,
      'category': category,
      'sizeLabel': sizeLabel,
      'uploadedDate': uploadedDate,
      'base64Data': base64Data,
    };
  }

  factory PatientAttachment.fromMap(Map<String, dynamic> map) {
    return PatientAttachment(
      id: map['id'] as int?,
      patientId: (map['patientId'] as int?) ?? 1,
      fileName: (map['fileName'] ?? 'report.pdf') as String,
      fileType: (map['fileType'] ?? 'Document') as String,
      category: (map['category'] ?? 'Lab Report') as String,
      sizeLabel: (map['sizeLabel'] ?? '240 KB') as String,
      uploadedDate: (map['uploadedDate'] ?? 'Today') as String,
      base64Data: map['base64Data'] as String?,
    );
  }
}

class PatientRecord {
  final int? id;
  final String name;
  final int age;
  final String gender;
  final String bloodGroup;
  final String phone;
  final String diagnosis;
  final String status; // 'Outpatient', 'Critical', 'Follow-Up'
  final String notes;
  final String lastVisit;
  final String? avatarBase64;

  const PatientRecord({
    this.id,
    required this.name,
    required this.age,
    required this.gender,
    required this.bloodGroup,
    required this.phone,
    required this.diagnosis,
    required this.status,
    required this.notes,
    required this.lastVisit,
    this.avatarBase64,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'age': age,
      'gender': gender,
      'bloodGroup': bloodGroup,
      'phone': phone,
      'diagnosis': diagnosis,
      'status': status,
      'notes': notes,
      'lastVisit': lastVisit,
      'avatarBase64': avatarBase64,
    };
  }

  factory PatientRecord.fromMap(Map<String, dynamic> map) {
    return PatientRecord(
      id: map['id'] as int?,
      name: (map['name'] ?? '') as String,
      age: map['age'] is int
          ? map['age'] as int
          : int.tryParse('${map['age']}') ?? 30,
      gender: (map['gender'] ?? 'Female') as String,
      bloodGroup: (map['bloodGroup'] ?? 'O+') as String,
      phone: (map['phone'] ?? '') as String,
      diagnosis: (map['diagnosis'] ?? '') as String,
      status: (map['status'] ?? 'Outpatient') as String,
      notes: (map['notes'] ?? '') as String,
      lastVisit: (map['lastVisit'] ?? 'Oct 2026') as String,
      avatarBase64: map['avatarBase64'] as String?,
    );
  }

  PatientRecord copyWith({
    int? id,
    String? name,
    int? age,
    String? gender,
    String? bloodGroup,
    String? phone,
    String? diagnosis,
    String? status,
    String? notes,
    String? lastVisit,
    String? avatarBase64,
  }) {
    return PatientRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      phone: phone ?? this.phone,
      diagnosis: diagnosis ?? this.diagnosis,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      lastVisit: lastVisit ?? this.lastVisit,
      avatarBase64: avatarBase64 ?? this.avatarBase64,
    );
  }
}
