class MemberModel {
  final int? id;
  final String name;
  final String email;
  final int age;
  final String gender;
  final String department;
  final String? imageBase64;
  final int avatarColorHex;

  const MemberModel({
    this.id,
    required this.name,
    required this.email,
    required this.age,
    required this.gender,
    required this.department,
    this.imageBase64,
    this.avatarColorHex = 0xFF4F46E5,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'email': email,
      'age': age,
      'gender': gender,
      'department': department,
      'imageBase64': imageBase64,
      'avatarColorHex': avatarColorHex,
    };
  }

  factory MemberModel.fromMap(Map<String, dynamic> map) {
    return MemberModel(
      id: map['id'] as int?,
      name: (map['name'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      age: map['age'] is int
          ? map['age'] as int
          : int.tryParse('${map['age']}') ?? 20,
      gender: (map['gender'] ?? 'Female') as String,
      department: (map['department'] ?? 'Computer Science') as String,
      imageBase64: map['imageBase64'] as String?,
      avatarColorHex: (map['avatarColorHex'] as int?) ?? 0xFF4F46E5,
    );
  }

  MemberModel copyWith({
    int? id,
    String? name,
    String? email,
    int? age,
    String? gender,
    String? department,
    String? imageBase64,
    int? avatarColorHex,
  }) {
    return MemberModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      department: department ?? this.department,
      imageBase64: imageBase64 ?? this.imageBase64,
      avatarColorHex: avatarColorHex ?? this.avatarColorHex,
    );
  }
}
