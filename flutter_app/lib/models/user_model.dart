class AppUser {
  final String namaLengkap;
  final String role;
  final String username;

  const AppUser({
    required this.namaLengkap,
    required this.role,
    this.username = '',
  });

  bool get isAdmin => role.trim().toUpperCase() == 'ADMIN';

  String get initials {
    final parts = namaLengkap
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'PK';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      namaLengkap: (json['nama_lengkap'] ?? json['name'] ?? 'Pengguna PKK').toString(),
      role: (json['role'] ?? 'KADER').toString(),
      username: (json['username'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'nama_lengkap': namaLengkap,
        'role': role,
        'username': username,
      };
}
