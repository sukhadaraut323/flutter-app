class UserModel {
  final String id;
  final String name;
  final String email;
  final String? phoneNumber;
  final String? bloodType;
  final bool isDonor;
  final List<String> organsDonating;
  final String? address;
  final String? city;
  final String? state;
  final DateTime? lastDonationDate;
  final String? profileImage;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phoneNumber,
    this.bloodType,
    required this.isDonor,
    required this.organsDonating,
    this.address,
    this.city,
    this.state,
    this.lastDonationDate,
    this.profileImage,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phoneNumber': phoneNumber,
      'bloodType': bloodType,
      'isDonor': isDonor ? 1 : 0,
      'organsDonating': organsDonating.join(','),
      'address': address,
      'city': city,
      'state': state,
      'lastDonationDate': lastDonationDate?.toIso8601String(),
      'profileImage': profileImage,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phoneNumber: map['phoneNumber'],
      bloodType: map['bloodType'],
      isDonor: map['isDonor'] == 1,
      organsDonating: map['organsDonating']?.split(',') ?? [],
      address: map['address'],
      city: map['city'],
      state: map['state'],
      lastDonationDate: map['lastDonationDate'] != null
          ? DateTime.parse(map['lastDonationDate'])
          : null,
      profileImage: map['profileImage'],
    );
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phoneNumber,
    String? bloodType,
    bool? isDonor,
    List<String>? organsDonating,
    String? address,
    String? city,
    String? state,
    DateTime? lastDonationDate,
    String? profileImage,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      bloodType: bloodType ?? this.bloodType,
      isDonor: isDonor ?? this.isDonor,
      organsDonating: organsDonating ?? this.organsDonating,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      lastDonationDate: lastDonationDate ?? this.lastDonationDate,
      profileImage: profileImage ?? this.profileImage,
    );
  }
}
