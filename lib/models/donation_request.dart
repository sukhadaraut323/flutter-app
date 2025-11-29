class DonationRequest {
  final String id;
  final String requesterId;
  final String? bloodType;
  final String? organ;
  final String urgencyLevel;
  final String? hospitalName;
  final String? hospitalAddress;
  final DateTime requestDate;
  final String status;
  final String? description;
  final double? latitude;
  final double? longitude;

  DonationRequest({
    required this.id,
    required this.requesterId,
    this.bloodType,
    this.organ,
    required this.urgencyLevel,
    this.hospitalName,
    this.hospitalAddress,
    required this.requestDate,
    required this.status,
    this.description,
    this.latitude,
    this.longitude,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'requesterId': requesterId,
      'bloodType': bloodType,
      'organ': organ,
      'urgencyLevel': urgencyLevel,
      'hospitalName': hospitalName,
      'hospitalAddress': hospitalAddress,
      'requestDate': requestDate.toIso8601String(),
      'status': status,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory DonationRequest.fromMap(Map<String, dynamic> map) {
    return DonationRequest(
      id: map['id'],
      requesterId: map['requesterId'],
      bloodType: map['bloodType'],
      organ: map['organ'],
      urgencyLevel: map['urgencyLevel'],
      hospitalName: map['hospitalName'],
      hospitalAddress: map['hospitalAddress'],
      requestDate: DateTime.parse(map['requestDate']),
      status: map['status'],
      description: map['description'],
      latitude: map['latitude'],
      longitude: map['longitude'],
    );
  }
}
