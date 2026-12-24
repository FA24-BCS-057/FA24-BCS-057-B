/// Academic domain constants and registrar metadata for SylvaAcad 057.
class AcademicConstants {
  const AcademicConstants._();

  static const String appName = 'SylvaAcad 057';
  static const String appSubtitle = 'Botanical Heritage Registrar Console';
  static const String studentName = 'Samiya';
  static const String studentRoll = 'FA24-BCS-057';
  static const String appVersion = '1.0.0+1';
  static const String localDatabaseName = 'sylva_acad_057_registry.db';

  static const List<String> departments = [
    'Computer Science',
    'Software Engineering',
    'Artificial Intelligence',
    'Data Science',
    'Electrical Engineering',
    'Business Administration',
    'Biotechnology',
    'Mathematics',
  ];

  static const List<int> semesters = [1, 2, 3, 4, 5, 6, 7, 8];

  static const List<String> genders = [
    'Female',
    'Male',
    'Prefer not to say',
  ];

  static const List<int> syncIntervalSecondsOptions = [15, 30, 60, 120, 300];
}
