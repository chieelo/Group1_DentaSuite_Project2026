
class Staff {
  final String id;
  final String username;
  final String firstName;
  final String lastName;
  final String email;
  final String contactNumber;
  final int userLevel;
  final bool status;
  final String createdAt;
  final String updatedAt;

  const Staff({
    required this.id,
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.contactNumber,
    required this.userLevel,
    required this.status,
    this.createdAt = '',
    this.updatedAt = '',
  });

  factory Staff.fromJson(Map<String, dynamic> json) {
    return Staff(
      id: json['a_id']?.toString() ?? '',
      username: json['a_username']?.toString() ?? '',
      firstName: json['a_firstname']?.toString() ?? '',
      lastName: json['a_lastname']?.toString() ?? '',
      email: json['a_email']?.toString() ?? '',
      contactNumber: json['a_contactnumber']?.toString() ?? '',
      userLevel: int.tryParse(
            json['a_userlvl']?.toString() ?? '',
          ) ??
          0,
      status: json['a_status'] == true ||
          json['a_status']?.toString().toLowerCase() == 'true',
      createdAt: json['createdAt']?.toString() ??
          json['created_at']?.toString() ??
          '',
      updatedAt: json['updatedAt']?.toString() ??
          json['updated_at']?.toString() ??
          '',
    );
  }

  String get fullName => '$firstName $lastName'.trim();

  String get role {
    switch (userLevel) {
      case 0:
        return 'Admin';
      case 1:
        return 'Dentist';
      case 2:
        return 'Assistant';
      default:
        return 'Unknown';
    }
  }

  String get accountStatus => status ? 'Active' : 'Inactive';
}
