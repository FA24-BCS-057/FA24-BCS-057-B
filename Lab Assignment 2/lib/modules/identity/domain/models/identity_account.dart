/// Immutable domain representation of an authenticated KinetixAuth 057 user.
class IdentityAccount {
  const IdentityAccount({
    required this.id,
    required this.email,
    required this.emailVerified,
    required this.createdAt,
    this.fullName = '',
    this.department = '',
    this.bio = '',
    this.lastSignInAt,
    this.updatedAt,
    this.sessionExpiresAt,
    this.rememberSession = true,
  });

  final String id;
  final String email;
  final String fullName;
  final String department;
  final String bio;
  final bool emailVerified;
  final DateTime createdAt;
  final DateTime? lastSignInAt;
  final DateTime? updatedAt;
  final DateTime? sessionExpiresAt;
  final bool rememberSession;

  String get displayName {
    final trimmed = fullName.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final atIndex = email.indexOf('@');
    if (atIndex > 0) {
      return email.substring(0, atIndex);
    }
    return 'Kinetix Member';
  }

  String get initials {
    final parts = displayName
        .split(RegExp(r'[\s._-]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'KX';
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String get shortId {
    if (id.length <= 14) return id;
    return '${id.substring(0, 8)}...${id.substring(id.length - 4)}';
  }

  IdentityAccount copyWith({
    String? id,
    String? email,
    String? fullName,
    String? department,
    String? bio,
    bool? emailVerified,
    DateTime? createdAt,
    DateTime? lastSignInAt,
    DateTime? updatedAt,
    DateTime? sessionExpiresAt,
    bool? rememberSession,
  }) {
    return IdentityAccount(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      department: department ?? this.department,
      bio: bio ?? this.bio,
      emailVerified: emailVerified ?? this.emailVerified,
      createdAt: createdAt ?? this.createdAt,
      lastSignInAt: lastSignInAt ?? this.lastSignInAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sessionExpiresAt: sessionExpiresAt ?? this.sessionExpiresAt,
      rememberSession: rememberSession ?? this.rememberSession,
    );
  }
}
