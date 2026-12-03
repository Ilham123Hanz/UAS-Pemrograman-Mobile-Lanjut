class User {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String role;
  final String? token;
  final UserProfile? profile;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
    this.token,
    this.profile,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      role: json['role'] ?? 'customer',
      token: json['token'],
      profile: json['profile'] != null ? UserProfile.fromJson(json['profile']) : null,
    );
  }

  factory User.fromLoginResponse(Map<String, dynamic> json) {
    final data = json['data'] ?? json;
    return User(
      id: data['user']['id'] ?? 0,
      name: data['user']['name'] ?? '',
      email: data['user']['email'] ?? '',
      phone: data['user']['phone'],
      role: data['user']['role'] ?? 'customer',
      token: data['token'],
      profile: data['profile'] != null ? UserProfile.fromJson(data['profile']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'token': token,
      'profile': profile?.toJson(),
    };
  }

  String get displayName => name;
  String get initials => name.isNotEmpty ? name[0].toUpperCase() : 'U';
}

class UserProfile {
  final String fullName;
  final String? gender;
  final String? birthDate;
  final String? avatar;
  final String? address;
  final String? city;
  final String? province;
  final String? postalCode;

  UserProfile({
    required this.fullName,
    this.gender,
    this.birthDate,
    this.avatar,
    this.address,
    this.city,
    this.province,
    this.postalCode,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      fullName: json['full_name'] ?? '',
      gender: json['gender'],
      birthDate: json['birth_date'],
      avatar: json['avatar'],
      address: json['address'],
      city: json['city'],
      province: json['province'],
      postalCode: json['postal_code'],
    );
  }

  UserProfile copyWith({
    String? fullName,
    String? gender,
    String? birthDate,
    String? avatar,
    String? address,
    String? city,
    String? province,
    String? postalCode,
  }) {
    return UserProfile(
      fullName: fullName ?? this.fullName,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      avatar: avatar ?? this.avatar,
      address: address ?? this.address,
      city: city ?? this.city,
      province: province ?? this.province,
      postalCode: postalCode ?? this.postalCode,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'full_name': fullName,
      'gender': gender,
      'birth_date': birthDate,
      'avatar': avatar,
      'address': address,
      'city': city,
      'province': province,
      'postal_code': postalCode,
    };
  }
}