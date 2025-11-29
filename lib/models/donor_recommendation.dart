class DonorRecommendation {
  final String donorId;
  final String donorName;
  final String? bloodType;
  final double matchScore; // 0.0 to 100.0
  final double distanceKm;
  final String? city;
  final String? state;
  final List<String> compatibleOrgans;
  final String matchReason; // Why this donor was recommended
  final DateTime? lastDonationDate;
  final bool isAvailable; // Based on donation eligibility (8 weeks for blood)

  DonorRecommendation({
    required this.donorId,
    required this.donorName,
    this.bloodType,
    required this.matchScore,
    required this.distanceKm,
    this.city,
    this.state,
    required this.compatibleOrgans,
    required this.matchReason,
    this.lastDonationDate,
    required this.isAvailable,
  });
}

