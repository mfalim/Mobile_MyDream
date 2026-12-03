class MemberProfile {
  const MemberProfile({
    required this.id,
    required this.name,
    this.callSign,
    this.phone,
    this.email,
    this.htCode,
    this.domicile,
    this.emergencyName,
    this.emergencyPhone,
    this.divisionId,
    this.positionId,
    this.specializationId,
    this.positionName,
    this.divisionName,
    this.specializationName,
    this.attendanceStatus,
    this.status,
  });

  final int id;
  final String name;
  final String? callSign;
  final String? phone;
  final String? email;
  final String? htCode;
  final String? domicile;
  final String? emergencyName;
  final String? emergencyPhone;
  final int? divisionId;
  final int? positionId;
  final int? specializationId;
  final String? positionName;
  final String? divisionName;
  final String? specializationName;
  final String? attendanceStatus;
  final String? status;

  bool get isProfileCompleted =>
      callSign != null && callSign!.trim().isNotEmpty;

  static int? _parseInt(dynamic value) {
    if (value is int) return value;
    if (value == null) return null;
    return int.tryParse(value.toString());
  }

  static String? _parseCategoryName(dynamic raw, dynamic fallback) {
    if (raw is Map) {
      return raw['name']?.toString();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return raw;
    }
    final fb = fallback?.toString();
    return (fb != null && fb.trim().isNotEmpty) ? fb : null;
  }

  factory MemberProfile.fromJson(Map<String, dynamic> json) {
    final root = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    return MemberProfile(
      id: _parseInt(root['id']) ?? 0,
      name: root['name']?.toString() ?? '',
      callSign: root['call_sign']?.toString(),
      phone: root['phone']?.toString(),
      email: root['email']?.toString(),
      htCode: root['ht_code']?.toString(),
      domicile: root['domicile']?.toString(),
      emergencyName: root['emergency_name']?.toString(),
      emergencyPhone: root['emergency_phone']?.toString(),
      divisionId: _parseInt(root['division_id']),
      positionId: _parseInt(root['position_id']),
      specializationId: _parseInt(root['specialization_id']),
      positionName: _parseCategoryName(root['position'], root['position_name']),
      divisionName: _parseCategoryName(root['division'], root['division_name']),
      specializationName: _parseCategoryName(
        root['specialization'],
        root['specialization_name'],
      ),
      attendanceStatus: root['attendance_status']?.toString(),
      status: root['status']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'call_sign': callSign,
        'phone': phone,
        'email': email,
        'ht_code': htCode,
        'domicile': domicile,
        'emergency_name': emergencyName,
        'emergency_phone': emergencyPhone,
        'division_id': divisionId,
        'position_id': positionId,
        'specialization_id': specializationId,
      };
}
