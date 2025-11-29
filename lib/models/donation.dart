class Donation {
  final String id;
  final String donorId;
  final String requestId;
  final DateTime donationDate;
  final String type;
  final String? hospitalName;
  final String status;
  final String? notes;

  Donation({
    required this.id,
    required this.donorId,
    required this.requestId,
    required this.donationDate,
    required this.type,
    this.hospitalName,
    required this.status,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'donorId': donorId,
      'requestId': requestId,
      'donationDate': donationDate.toIso8601String(),
      'type': type,
      'hospitalName': hospitalName,
      'status': status,
      'notes': notes,
    };
  }

  factory Donation.fromMap(Map<String, dynamic> map) {
    return Donation(
      id: map['id'],
      donorId: map['donorId'],
      requestId: map['requestId'],
      donationDate: DateTime.parse(map['donationDate']),
      type: map['type'],
      hospitalName: map['hospitalName'],
      status: map['status'],
      notes: map['notes'],
    );
  }
}
