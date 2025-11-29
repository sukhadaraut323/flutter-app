import 'package:sqflite/sqflite.dart';
import '../models/reward.dart';
import '../services/database_helper.dart';

class GamificationService {
  final DatabaseHelper _db = DatabaseHelper();

  // Points system
  static const int POINTS_DONATION = 100;
  static const int POINTS_FIRST_DONATION = 50;
  static const int POINTS_STREAK_BONUS = 25;
  static const int POINTS_MILESTONE_BONUS = 100;

  // Badge definitions
  static const List<Map<String, dynamic>> BADGES = [
    {
      'id': 'first_donation',
      'name': 'First Blood',
      'icon': '🩸',
      'description': 'Made your first donation',
      'points': 50,
    },
    {
      'id': 'bronze_donor',
      'name': 'Bronze Donor',
      'icon': '🥉',
      'description': 'Completed 3 donations',
      'points': 100,
      'requirement': 3,
    },
    {
      'id': 'silver_donor',
      'name': 'Silver Donor',
      'icon': '🥈',
      'description': 'Completed 10 donations',
      'points': 200,
      'requirement': 10,
    },
    {
      'id': 'gold_donor',
      'name': 'Gold Donor',
      'icon': '🥇',
      'description': 'Completed 25 donations',
      'points': 500,
      'requirement': 25,
    },
    {
      'id': 'platinum_donor',
      'name': 'Platinum Donor',
      'icon': '💎',
      'description': 'Completed 50 donations',
      'points': 1000,
      'requirement': 50,
    },
    {
      'id': 'streak_7',
      'name': 'Weekly Warrior',
      'icon': '🔥',
      'description': '7-day donation streak',
      'points': 150,
    },
    {
      'id': 'streak_30',
      'name': 'Monthly Champion',
      'icon': '⭐',
      'description': '30-day donation streak',
      'points': 500,
    },
  ];

  // Award points for donation
  Future<Reward> awardDonationPoints({
    required String userId,
    bool isFirstDonation = false,
  }) async {
    try {
      int points = POINTS_DONATION;
      
      if (isFirstDonation) {
        points += POINTS_FIRST_DONATION;
      }

      // Check for streak bonus
      final stats = await getUserStats(userId);
      if (stats.currentStreak > 0) {
        points += POINTS_STREAK_BONUS;
      }

      final reward = Reward(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        points: points,
        rewardType: 'donation',
        description: isFirstDonation
            ? 'First donation completed!'
            : 'Donation completed',
        earnedDate: DateTime.now(),
      );

      await _saveReward(reward);
      await _updateUserStats(userId, points, incrementDonations: true);
      
      // Check and award badges
      await _checkAndAwardBadges(userId);

      return reward;
    } catch (e) {
      print('Error awarding donation points: $e');
      rethrow;
    }
  }

  // Get user statistics
  Future<UserStats> getUserStats(String userId) async {
    try {
      final db = await _db.database;
      final maps = await db.query(
        'user_stats',
        where: 'userId = ?',
        whereArgs: [userId],
      );

      if (maps.isEmpty) {
        // Create default stats
        final defaultStats = UserStats(
          userId: userId,
          totalPoints: 0,
          totalDonations: 0,
          badgesEarned: 0,
          currentStreak: 0,
          longestStreak: 0,
        );
        await _saveUserStats(defaultStats);
        return defaultStats;
      }

      return UserStats.fromMap(maps.first);
    } catch (e) {
      print('Error getting user stats: $e');
      return UserStats(
        userId: userId,
        totalPoints: 0,
        totalDonations: 0,
        badgesEarned: 0,
        currentStreak: 0,
        longestStreak: 0,
      );
    }
  }

  // Get user rewards/badges
  Future<List<Reward>> getUserRewards(String userId) async {
    try {
      final db = await _db.database;
      final maps = await db.query(
        'rewards',
        where: 'userId = ?',
        whereArgs: [userId],
        orderBy: 'earnedDate DESC',
      );

      return maps.map((map) => Reward.fromMap(map)).toList();
    } catch (e) {
      print('Error getting user rewards: $e');
      return [];
    }
  }

  // Get earned badges
  Future<List<Reward>> getEarnedBadges(String userId) async {
    try {
      final rewards = await getUserRewards(userId);
      return rewards.where((r) => r.rewardType == 'badge').toList();
    } catch (e) {
      return [];
    }
  }

  // Check and award badges based on user stats
  Future<void> _checkAndAwardBadges(String userId) async {
    try {
      final stats = await getUserStats(userId);
      final earnedBadges = await getEarnedBadges(userId);
      final earnedBadgeIds = earnedBadges.map((b) => b.badgeName).toSet();

      for (final badge in BADGES) {
        if (earnedBadgeIds.contains(badge['id'])) continue;

        bool shouldAward = false;

        // Check donation count badges
        if (badge['requirement'] != null) {
          if (stats.totalDonations >= badge['requirement']) {
            shouldAward = true;
          }
        }
        // Check first donation badge
        else if (badge['id'] == 'first_donation' && stats.totalDonations >= 1) {
          shouldAward = true;
        }
        // Check streak badges
        else if (badge['id'] == 'streak_7' && stats.currentStreak >= 7) {
          shouldAward = true;
        } else if (badge['id'] == 'streak_30' && stats.currentStreak >= 30) {
          shouldAward = true;
        }

        if (shouldAward) {
          final reward = Reward(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            userId: userId,
            points: badge['points'] ?? 0,
            rewardType: 'badge',
            description: badge['description'],
            earnedDate: DateTime.now(),
            badgeName: badge['id'],
            badgeIcon: badge['icon'],
          );

          await _saveReward(reward);
          await _updateUserStats(userId, badge['points'] ?? 0);
        }
      }
    } catch (e) {
      print('Error checking badges: $e');
    }
  }

  // Save reward to database
  Future<void> _saveReward(Reward reward) async {
    try {
      final db = await _db.database;
      await db.insert(
        'rewards',
        reward.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      print('Error saving reward: $e');
      rethrow;
    }
  }

  // Update user statistics
  Future<void> _updateUserStats(
    String userId,
    int pointsToAdd, {
    bool incrementDonations = false,
  }) async {
    try {
      final stats = await getUserStats(userId);
      final user = await _db.getUser(userId);

      // Calculate streak
      int currentStreak = stats.currentStreak;
      if (user?.lastDonationDate != null) {
        final daysSince = DateTime.now()
            .difference(user!.lastDonationDate!)
            .inDays;
        if (daysSince <= 60) {
          // Within 60 days is considered a streak
          currentStreak = (currentStreak + 1).clamp(0, 365);
        } else {
          currentStreak = 1; // Reset streak
        }
      } else {
        currentStreak = 1;
      }

      final updatedStats = UserStats(
        userId: userId,
        totalPoints: stats.totalPoints + pointsToAdd,
        totalDonations: incrementDonations
            ? stats.totalDonations + 1
            : stats.totalDonations,
        badgesEarned: stats.badgesEarned,
        lastDonationDate: user?.lastDonationDate,
        currentStreak: currentStreak,
        longestStreak: currentStreak > stats.longestStreak
            ? currentStreak
            : stats.longestStreak,
      );

      await _saveUserStats(updatedStats);
    } catch (e) {
      print('Error updating user stats: $e');
    }
  }

  // Save user stats to database
  Future<void> _saveUserStats(UserStats stats) async {
    try {
      final db = await _db.database;
      await db.insert(
        'user_stats',
        stats.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      print('Error saving user stats: $e');
    }
  }

  // Record a donation (to be called when user confirms donation)
  Future<void> recordDonation(String userId) async {
    try {
      final stats = await getUserStats(userId);
      final isFirstDonation = stats.totalDonations == 0;
      
      await awardDonationPoints(
        userId: userId,
        isFirstDonation: isFirstDonation,
      );

      // Update last donation date in user model
      final user = await _db.getUser(userId);
      if (user != null) {
        final updatedUser = user.copyWith(
          lastDonationDate: DateTime.now(),
        );
        await _db.updateUser(updatedUser);
      }
    } catch (e) {
      print('Error recording donation: $e');
      rethrow;
    }
  }
}

