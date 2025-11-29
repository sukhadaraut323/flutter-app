import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/reward.dart';
import '../services/auth_service.dart';
import '../services/gamification_service.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  final _gamificationService = GamificationService();
  late Future<UserModel?> _userFuture;
  late Future<UserStats> _statsFuture;
  late Future<List<Reward>> _badgesFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = _authService.getCurrentUser();
    _loadGamificationData();
  }

  Future<void> _loadGamificationData() async {
    final user = await _authService.getCurrentUser();
    if (user != null) {
      setState(() {
        _statsFuture = _gamificationService.getUserStats(user.id);
        _badgesFuture = _gamificationService.getEarnedBadges(user.id);
      });
    }
  }

  Future<void> _navigateToEditProfile(UserModel user) async {
    final result = await Navigator.push<UserModel>(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(user: user),
      ),
    );

    if (result != null) {
      setState(() {
        _userFuture = _authService.getCurrentUser(); // Reload from database to get fresh data
      });
      _loadGamificationData(); // Reload gamification data as well
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: FutureBuilder<UserModel?>(
        future: _userFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final user = snapshot.data;
          if (user == null) {
            return const Center(child: Text('User not found'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: CircleAvatar(
                    backgroundImage: user.profileImage != null
                        ? NetworkImage(user.profileImage!)
                        : null,
                    child: user.profileImage == null
                        ? Text(user.name[0].toUpperCase())
                        : null,
                  ),
                  title: Text(user.name),
                  subtitle: Text(user.email),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _navigateToEditProfile(user),
                  ),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Blood Type'),
                  trailing: Text(user.bloodType ?? 'Not specified'),
                ),
                ListTile(
                  title: const Text('Donor Status'),
                  trailing: Text(user.isDonor ? 'Active Donor' : 'Not a Donor'),
                ),
                if (user.phoneNumber != null)
                  ListTile(
                    title: const Text('Phone Number'),
                    trailing: Text(user.phoneNumber!),
                  ),
                if (user.lastDonationDate != null)
                  ListTile(
                    title: const Text('Last Donation'),
                    trailing:
                        Text(user.lastDonationDate!.toString().split(' ')[0]),
                  ),
                if (user.isDonor && user.organsDonating.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'Organs Available for Donation:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: user.organsDonating.map((organ) {
                      return Chip(label: Text(organ));
                    }).toList(),
                  ),
                ],
                // Gamification Section
                FutureBuilder<UserStats>(
                  future: _statsFuture,
                  builder: (context, statsSnapshot) {
                    if (statsSnapshot.hasData && statsSnapshot.data != null) {
                      final stats = statsSnapshot.data!;
                      return Card(
                        margin: const EdgeInsets.only(top: 16, bottom: 16),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.emoji_events,
                                      color: Color(0xFFFFD700)),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Achievements & Rewards',
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  Column(
                                    children: [
                                      Text(
                                        '${stats.totalPoints}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Points',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                  Column(
                                    children: [
                                      Text(
                                        '${stats.totalDonations}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Donations',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                  Column(
                                    children: [
                                      Text(
                                        '${stats.longestStreak}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Best Streak',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (user.isDonor) ...[
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () => _recordDonation(user),
                                    icon: const Icon(Icons.bloodtype),
                                    label: const Text('Record Donation'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
                // Badges Section - Only show for donors
                if (user.isDonor)
                  FutureBuilder<List<Reward>>(
                    future: _badgesFuture,
                    builder: (context, badgesSnapshot) {
                      if (badgesSnapshot.hasData &&
                          badgesSnapshot.data!.isNotEmpty) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16.0),
                              child: Text(
                                'Earned Badges',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: badgesSnapshot.data!.map((badge) {
                                return Tooltip(
                                  message: badge.description,
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Theme.of(context).colorScheme.primary,
                                        width: 2,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          badge.badgeIcon ?? '🏆',
                                          style: const TextStyle(fontSize: 32),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          badge.badgeName ?? 'Badge',
                                          style: Theme.of(context).textTheme.bodySmall,
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                const SizedBox(height: 16),
                if (user.address != null ||
                    user.city != null ||
                    user.state != null)
                  ListTile(
                    title: const Text('Address'),
                    subtitle: Text(
                      [user.address, user.city, user.state]
                          .where((e) => e != null)
                          .join(', '),
                    ),
                  ),
                const SizedBox(height: 32),
                Center(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _showDeleteAccountDialog(),
                    child: const Text('Delete Account'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showDeleteAccountDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
          'Are you sure you want to delete your account? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // Show loading indicator
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: CircularProgressIndicator(),
          ),
        );
      }

      final success = await _authService.deleteAccount();

      if (mounted) {
        // Close loading indicator
        Navigator.pop(context);

        if (success) {
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Account deleted successfully'),
              duration: Duration(seconds: 2),
            ),
          );

          // Short delay to show the message before navigation
          await Future.delayed(const Duration(seconds: 2));

          // Navigate to login screen and clear all previous routes
          if (mounted) {
            Navigator.pushNamedAndRemoveUntil(
                context, '/login', (route) => false);
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete account. Please try again.'),
            ),
          );
        }
      }
    }
  }

  Future<void> _recordDonation(UserModel user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Record Donation'),
        content: const Text(
          'Have you completed a donation? This will update your stats and award points.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      try {
        await _gamificationService.recordDonation(user.id);
        
        if (mounted) {
          Navigator.pop(context); // Close loading
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Donation recorded! Points awarded.'),
              backgroundColor: Colors.green,
            ),
          );

          // Reload data
          _loadGamificationData();
          setState(() {
            _userFuture = _authService.getCurrentUser();
          });
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // Close loading
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error recording donation: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}
