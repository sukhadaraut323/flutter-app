import "package:flutter/material.dart";
import "../services/auth_service.dart";
import "../services/recommendation_service.dart";
import "../services/gamification_service.dart";
import "../services/request_service.dart";
import "../models/user_model.dart";
import "../models/donor_recommendation.dart";
import "../models/donation_request.dart";
import "../models/reward.dart";
import "../screens/profile_screen.dart";
import "create_request_screen.dart";
import "../widgets/location_widget.dart";

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _authService = AuthService();
  final _recommendationService = RecommendationService();
  final _gamificationService = GamificationService();
  int _currentIndex = 0;
  UserModel? _currentUser;
  List<DonorRecommendation> _recommendations = [];
  UserStats? _userStats;
  bool _isLoadingRecommendations = false;
  final GlobalKey<RecipientRequestsViewState> _requestsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = await _authService.getCurrentUser();
    if (mounted) {
      setState(() {
        _currentUser = user;
      });
      if (user != null) {
        _loadRecommendations();
        _loadUserStats();
      }
    }
  }

  Future<void> _loadRecommendations() async {
    if (_currentUser == null) return;
    
    setState(() {
      _isLoadingRecommendations = true;
    });

    try {
      final recommendations = await _recommendationService.getRecommendedDonors(
        requesterId: _currentUser!.id,
        requiredBloodType: _currentUser!.bloodType,
        maxResults: 5,
      );

      if (mounted) {
        setState(() {
          _recommendations = recommendations;
          _isLoadingRecommendations = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingRecommendations = false;
        });
      }
    }
  }

  Future<void> _loadUserStats() async {
    if (_currentUser == null) return;

    try {
      final stats = await _gamificationService.getUserStats(_currentUser!.id);

      if (mounted) {
        setState(() {
          _userStats = stats;
        });
      }
    } catch (e) {
      // Error loading stats - continue without stats
    }
  }

  Future<void> _signOut() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.pushReplacementNamed(context, "/login");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Donor Connect"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
          ),
        ],
      ),
      body: _buildCurrentScreen(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: "Dashboard",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: "Profile",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: "Requests",
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentScreen() {
    switch (_currentIndex) {
      case 0:
        return _buildDashboardScreen();
      case 1:
        return const ProfileScreen();
      case 2:
        return _buildRequestsScreen();
      default:
        return _buildDashboardScreen();
    }
  }

  Widget _buildDashboardScreen() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Welcome back, ${_currentUser?.name ?? "User"}!",
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Blood Type: ${_currentUser?.bloodType ?? "Not specified"}",
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Status: ${_currentUser?.isDonor ?? false ? "Active Donor" : "Not a Donor"}",
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const LocationWidget(),
            const SizedBox(height: 24),
            Text(
              "Quick Actions",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _currentIndex = 1);
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text("Edit Profile"),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _currentIndex = 2);
                    },
                    icon: const Icon(Icons.notifications),
                    label: const Text("View Requests"),
                  ),
                ),
              ],
            ),
            if (_currentUser?.isDonor ?? false) ...[
              const SizedBox(height: 24),
              Text(
                "Your Donation Preferences",
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (_currentUser?.organsDonating ?? [])
                    .map((organ) => Chip(label: Text(organ)))
                    .toList(),
              ),
            ],
            // Gamification Section
            if (_userStats != null) ...[
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.emoji_events, color: Color(0xFFFFD700)),
                          const SizedBox(width: 8),
                          Text(
                            "Your Achievements",
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatItem(
                            context,
                            "${_userStats!.totalPoints}",
                            "Points",
                            Icons.star,
                          ),
                          _buildStatItem(
                            context,
                            "${_userStats!.totalDonations}",
                            "Donations",
                            Icons.bloodtype,
                          ),
                          _buildStatItem(
                            context,
                            "${_userStats!.badgesEarned}",
                            "Badges",
                            Icons.workspace_premium,
                          ),
                        ],
                      ),
                      if (_userStats!.currentStreak > 0) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFE0B2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.local_fire_department,
                                  color: Colors.orange),
                              const SizedBox(width: 8),
                              Text(
                                "Current Streak: ${_userStats!.currentStreak} days",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            // AI Recommendations Section
            if (!(_currentUser?.isDonor ?? false)) ...[
              const SizedBox(height: 24),
              Text(
                "Recommended Donors",
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              if (_isLoadingRecommendations)
                const Center(child: CircularProgressIndicator())
              else if (_recommendations.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Icon(Icons.search, size: 48, color: Colors.grey),
                        const SizedBox(height: 8),
                        const Text(
                          "No donors found",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ..._recommendations.map((rec) => _buildRecommendationCard(context, rec)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(BuildContext context, String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary, size: 28),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildRecommendationCard(BuildContext context, DonorRecommendation rec) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rec.donorName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      if (rec.bloodType != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.bloodtype, size: 16, color: Colors.red),
                            const SizedBox(width: 4),
                            Text(
                              "Blood Type: ${rec.bloodType}",
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "${rec.matchScore.toStringAsFixed(0)}% Match",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (rec.compatibleOrgans.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: rec.compatibleOrgans
                    .map((organ) => Chip(
                          label: Text(organ),
                          padding: EdgeInsets.zero,
                          labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    rec.matchReason,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  rec.isAvailable ? Icons.check_circle : Icons.schedule,
                  size: 16,
                  color: rec.isAvailable ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 4),
                Text(
                  rec.isAvailable ? "Available" : "Available soon",
                  style: TextStyle(
                    color: rec.isAvailable ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (rec.city != null || rec.state != null) ...[
                  const Spacer(),
                  Icon(Icons.location_on, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    "${rec.city ?? ''}${rec.city != null && rec.state != null ? ', ' : ''}${rec.state ?? ''}",
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestsScreen() {
    final isRecipient = !(_currentUser?.isDonor ?? false);
    if (isRecipient) {
      return RecipientRequestsView(key: _requestsKey, currentUser: _currentUser);
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.notifications_active,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          const Text(
            "No Donation Requests",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "You will be notified when there are donation requests in your area.",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

// Separate widget for recipient requests view
class RecipientRequestsView extends StatefulWidget {
  final UserModel? currentUser;

  const RecipientRequestsView({super.key, required this.currentUser});

  @override
  State<RecipientRequestsView> createState() => RecipientRequestsViewState();
}

class RecipientRequestsViewState extends State<RecipientRequestsView> {
  final _requestService = RequestService();
  List<DonationRequest> _requests = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    if (widget.currentUser == null) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      final requests = await _requestService.getRequestsByUser(widget.currentUser!.id);
      if (mounted) {
        setState(() {
          _requests = requests;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.notifications_active, color: Colors.red),
                      const SizedBox(width: 8),
                      Text(
                        "Your Requests",
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "Create and manage donation requests.",
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () async {
              final created = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CreateRequestScreen(),
                ),
              );
              if (created == true) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Request created successfully!')),
                  );
                }
                _loadRequests(); // Reload requests after creation
              }
            },
            icon: const Icon(Icons.add),
            label: const Text("Create Request"),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _requests.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.inbox, size: 64, color: Colors.grey),
                            SizedBox(height: 8),
                            Text("No requests yet", style: TextStyle(color: Colors.grey)),
                            SizedBox(height: 4),
                            Text("Tap 'Create Request' to get started", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadRequests,
                        child: ListView.builder(
                          itemCount: _requests.length,
                          itemBuilder: (context, index) {
                            final request = _requests[index];
                            return _buildRequestCard(context, request);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(BuildContext context, DonationRequest request) {
    Color statusColor;
    IconData statusIcon;
    
    switch (request.status.toLowerCase()) {
      case 'open':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'closed':
        statusColor = Colors.grey;
        statusIcon = Icons.cancel;
        break;
      case 'fulfilled':
        statusColor = Colors.blue;
        statusIcon = Icons.done_all;
        break;
      default:
        statusColor = Colors.orange;
        statusIcon = Icons.pending;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (request.bloodType != null)
                        Row(
                          children: [
                            const Icon(Icons.bloodtype, color: Colors.red, size: 20),
                            const SizedBox(width: 4),
                            Text(
                              request.bloodType!,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                            ),
                          ],
                        ),
                      if (request.organ != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          request.organ!,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 16, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        request.status.toUpperCase(),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.local_hospital, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    request.hospitalName ?? 'Hospital',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            if (request.hospitalAddress != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      request.hospitalAddress!,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getUrgencyColor(request.urgencyLevel).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${request.urgencyLevel} Urgency',
                    style: TextStyle(
                      color: _getUrgencyColor(request.urgencyLevel),
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  _formatDate(request.requestDate),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
              ],
            ),
            if (request.description != null && request.description!.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Divider(),
              Text(
                request.description!,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getUrgencyColor(String urgency) {
    switch (urgency.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes}m ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}