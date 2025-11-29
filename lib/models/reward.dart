class Reward {
  final String id;
  final String userId;
  final int points;
  final String rewardType; // 'donation', 'milestone', 'badge'
  final String description;
  final DateTime earnedDate;
  final String? badgeName;
  final String? badgeIcon;

  Reward({
    required this.id,
    required this.userId,
    required this.points,
    required this.rewardType,
    required this.description,
    required this.earnedDate,
    this.badgeName,
    this.badgeIcon,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'points': points,
      'rewardType': rewardType,
      'description': description,
      'earnedDate': earnedDate.toIso8601String(),
      'badgeName': badgeName,
      'badgeIcon': badgeIcon,
    };
  }

  factory Reward.fromMap(Map<String, dynamic> map) {
    return Reward(
      id: map['id'],
      userId: map['userId'],
      points: map['points'],
      rewardType: map['rewardType'],
      description: map['description'],
      earnedDate: DateTime.parse(map['earnedDate']),
      badgeName: map['badgeName'],
      badgeIcon: map['badgeIcon'],
    );
  }
}

class UserStats {
  final String userId;
  final int totalPoints;
  final int totalDonations;
  final int badgesEarned;
  final DateTime? lastDonationDate;
  final int currentStreak; // Days in current streak
  final int longestStreak; // Longest donation streak

  UserStats({
    required this.userId,
    required this.totalPoints,
    required this.totalDonations,
    required this.badgesEarned,
    this.lastDonationDate,
    required this.currentStreak,
    required this.longestStreak,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'totalPoints': totalPoints,
      'totalDonations': totalDonations,
      'badgesEarned': badgesEarned,
      'lastDonationDate': lastDonationDate?.toIso8601String(),
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
    };
  }

  factory UserStats.fromMap(Map<String, dynamic> map) {
    return UserStats(
      userId: map['userId'],
      totalPoints: map['totalPoints'] ?? 0,
      totalDonations: map['totalDonations'] ?? 0,
      badgesEarned: map['badgesEarned'] ?? 0,
      lastDonationDate: map['lastDonationDate'] != null
          ? DateTime.parse(map['lastDonationDate'])
          : null,
      currentStreak: map['currentStreak'] ?? 0,
      longestStreak: map['longestStreak'] ?? 0,
    );
  }
}

