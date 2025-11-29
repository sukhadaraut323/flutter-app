import '../models/user_model.dart';
import '../models/donor_recommendation.dart';
import '../services/database_helper.dart';
import '../services/location_service.dart';

class RecommendationService {
  final DatabaseHelper _db = DatabaseHelper();
  final LocationService _locationService = LocationService();

  // Blood type compatibility matrix
  final Map<String, List<String>> _bloodCompatibility = {
    'A+': ['A+', 'A-', 'AB+'],
    'A-': ['A-', 'AB+', 'AB-'],
    'B+': ['B+', 'B-', 'AB+'],
    'B-': ['B-', 'AB+', 'AB-'],
    'AB+': ['AB+'],
    'AB-': ['AB+', 'AB-'],
    'O+': ['A+', 'B+', 'AB+', 'O+'],
    'O-': ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'],
  };

  // Get recommended donors based on AI matching
  Future<List<DonorRecommendation>> getRecommendedDonors({
    required String requesterId,
    String? requiredBloodType,
    String? requiredOrgan,
    double? requesterLatitude,
    double? requesterLongitude,
    int maxResults = 10,
  }) async {
    try {
      // Get requester info
      final requester = await _db.getUser(requesterId);
      if (requester == null) return [];

      // Get current location if not provided
      double? lat = requesterLatitude;
      double? lon = requesterLongitude;
      
      if (lat == null || lon == null) {
        final position = await _locationService.getCurrentLocation();
        if (position != null) {
          lat = position.latitude;
          lon = position.longitude;
        }
      }

      // Get all active donors
      final allDonors = await _db.getDonorsByLocation(
        requester.city,
        requester.state,
      );

      if (allDonors.isEmpty) {
        // Fallback: get all donors regardless of location
        final db = await _db.database;
        final maps = await db.query(
          'users',
          where: 'isDonor = 1 AND id != ?',
          whereArgs: [requesterId],
        );
        allDonors.addAll(
          maps.map((map) => UserModel(
            id: map['id'] as String? ?? '',
            name: map['name'] as String? ?? '',
            email: map['email'] as String? ?? '',
            phoneNumber: map['phoneNumber'] as String?,
            bloodType: map['bloodType'] as String?,
            isDonor: (map['isDonor'] as int?) == 1,
            organsDonating: (map['organsDonating'] as String?)
                    ?.split(',')
                    .where((s) => s.isNotEmpty)
                    .toList() ??
                [],
            address: map['address'] as String?,
            city: map['city'] as String?,
            state: map['state'] as String?,
            lastDonationDate: map['lastDonationDate'] != null
                ? DateTime.parse(map['lastDonationDate'] as String)
                : null,
            profileImage: map['profileImage'] as String?,
          )).toList(),
        );
      }

      // Calculate match scores for each donor
      final recommendations = <DonorRecommendation>[];
      
      for (final donor in allDonors) {
        if (donor.id == requesterId) continue;

        final score = _calculateMatchScore(
          donor: donor,
          requiredBloodType: requiredBloodType ?? requester.bloodType,
          requiredOrgan: requiredOrgan,
          requesterLat: lat,
          requesterLon: lon,
          donorCity: donor.city,
          donorState: donor.state,
        );

        if (score.matchScore > 0) {
          recommendations.add(score);
        }
      }

      // Sort by match score (highest first)
      recommendations.sort((a, b) => b.matchScore.compareTo(a.matchScore));

      // Return top recommendations
      return recommendations.take(maxResults).toList();
    } catch (e) {
      print('Error getting recommended donors: $e');
      return [];
    }
  }

  DonorRecommendation _calculateMatchScore({
    required UserModel donor,
    String? requiredBloodType,
    String? requiredOrgan,
    double? requesterLat,
    double? requesterLon,
    String? donorCity,
    String? donorState,
  }) {
    double matchScore = 0.0;
    final reasons = <String>[];
    final compatibleOrgans = <String>[];

    // 1. Blood Type Compatibility (40% weight)
    if (requiredBloodType != null && donor.bloodType != null) {
      final compatibleTypes = _bloodCompatibility[donor.bloodType] ?? [];
      if (compatibleTypes.contains(requiredBloodType)) {
        matchScore += 40.0;
        reasons.add('Blood type compatible (${donor.bloodType} → $requiredBloodType)');
      } else if (donor.bloodType == requiredBloodType) {
        matchScore += 35.0;
        reasons.add('Exact blood type match (${donor.bloodType})');
      }
    }

    // 2. Organ Compatibility (30% weight)
    if (requiredOrgan != null && donor.organsDonating.isNotEmpty) {
      if (donor.organsDonating.contains(requiredOrgan)) {
        matchScore += 30.0;
        reasons.add('Donates $requiredOrgan');
        compatibleOrgans.add(requiredOrgan);
      } else {
        // Partial credit for related organs
        final relatedOrgans = _getRelatedOrgans(requiredOrgan);
        final hasRelated = donor.organsDonating
            .any((organ) => relatedOrgans.contains(organ));
        if (hasRelated) {
          matchScore += 15.0;
          reasons.add('Donates related organs');
        }
      }
    } else if (donor.organsDonating.isNotEmpty) {
      compatibleOrgans.addAll(donor.organsDonating);
      matchScore += 20.0;
      reasons.add('Active organ donor');
    }

    // 3. Location Proximity (20% weight)
    double distanceKm = 999.0;
    if (requesterLat != null && requesterLon != null && donorCity != null) {
      // Simplified distance calculation (in real app, use actual coordinates)
      if (donor.city != null && donor.state != null) {
        // Use city/state matching as proxy for distance
        distanceKm = 50.0; // Default for same city/state
        matchScore += 20.0;
        reasons.add('Same city/state area');
      } else {
        distanceKm = 200.0;
        matchScore += 10.0;
        reasons.add('Wider area');
      }
    }

    // 4. Availability (10% weight) - based on last donation date
    bool isAvailable = true;
    if (donor.lastDonationDate != null) {
      final daysSinceDonation = DateTime.now()
          .difference(donor.lastDonationDate!)
          .inDays;
      
      // Blood donation eligibility: 8 weeks (56 days)
      if (daysSinceDonation >= 56) {
        matchScore += 10.0;
        reasons.add('Eligible to donate');
        isAvailable = true;
      } else {
        final daysRemaining = 56 - daysSinceDonation;
        matchScore += 5.0;
        reasons.add('Available in $daysRemaining days');
        isAvailable = false;
      }
    } else {
      matchScore += 10.0;
      reasons.add('New donor (always eligible)');
      isAvailable = true;
    }

    return DonorRecommendation(
      donorId: donor.id,
      donorName: donor.name,
      bloodType: donor.bloodType,
      matchScore: matchScore.clamp(0.0, 100.0),
      distanceKm: distanceKm,
      city: donor.city,
      state: donor.state,
      compatibleOrgans: compatibleOrgans,
      matchReason: reasons.join(' • '),
      lastDonationDate: donor.lastDonationDate,
      isAvailable: isAvailable,
    );
  }

  List<String> _getRelatedOrgans(String organ) {
    // Organ relationship mapping for partial matching
    final organGroups = {
      'Heart': ['Heart', 'Lungs'],
      'Kidney': ['Kidney'],
      'Liver': ['Liver'],
      'Lungs': ['Lungs', 'Heart'],
      'Pancreas': ['Pancreas'],
      'Intestines': ['Intestines'],
      'Corneas': ['Corneas'],
    };
    return organGroups[organ] ?? [organ];
  }
}

