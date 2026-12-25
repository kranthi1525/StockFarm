
import 'package:flutter/material.dart';

import '../../auth/services/auth_service.dart';
import '../../auth/models/user_model.dart';

// Adjust this import according to your WelcomePage location.
import '../../onboarding/presentation/welcome_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const primaryColor = Color(0xFF214D35);
  static const backgroundColor = Color(0xFFF7F7EE);

  final AuthService _authService = AuthService();

  UserModel? _user;

  bool _isLoading = true;
  bool _isLoggingOut = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // ==========================================
  // LOAD CUSTOMER PROFILE
  // ==========================================

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = await _authService.getCurrentUser();

      if (!mounted) return;

      if (user == null) {
        _goToWelcome();
        return;
      }

      setState(() {
        _user = user;
      });
    } catch (e) {
      if (!mounted) return;

      debugPrint('Profile error: $e');

      setState(() {
        _error = 'Unable to load profile';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ==========================================
  // NAVIGATE TO WELCOME PAGE
  // ==========================================

  void _goToWelcome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const WelcomePage(),
      ),
      (route) => false,
    );
  }

  // ==========================================
  // LOGOUT
  // ==========================================

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),

        content: const Text(
          'Are you sure you want to logout?',
        ),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),

          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted || _isLoggingOut) {
      return;
    }

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await _authService.logout();

      if (!mounted) return;

      _goToWelcome();

    } catch (e) {
      if (!mounted) return;

      debugPrint('Logout error: $e');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to logout. Please try again.',
          ),
        ),
      );

    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  // ==========================================
  // REUSABLE CARD
  // ==========================================

  Widget _card(List<Widget> children) {
    return Container(
      width: double.infinity,

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),

      child: Column(
        children: children,
      ),
    );
  }

  // ==========================================
  // PROFILE INFORMATION TILE
  // ==========================================

  Widget _infoTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 5,
      ),

      leading: Container(
        padding: const EdgeInsets.all(10),

        decoration: BoxDecoration(
          color: const Color(0xFFE8EFE4),
          borderRadius: BorderRadius.circular(10),
        ),

        child: Icon(
          icon,
          color: primaryColor,
          size: 22,
        ),
      ),

      title: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: Colors.black54,
        ),
      ),

      subtitle: Text(
        value,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      ),
    );
  }

  // ==========================================
  // PROFILE HEADER
  // ==========================================

  Widget _buildProfileHeader() {
    final name = _user!.fullName.trim();

    final initial = name.isNotEmpty
        ? name.substring(0, 1).toUpperCase()
        : 'C';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),

      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(22),
      ),

      child: Column(
        children: [
          CircleAvatar(
            radius: 42,
            backgroundColor: const Color(0xFFDCEAD5),

            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            name.isEmpty ? 'Customer' : name,
            textAlign: TextAlign.center,

            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            _user!.email,
            textAlign: TextAlign.center,

            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 7,
            ),

            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(20),
            ),

            child: const Text(
              'StockFarm Customer',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // PERSONAL INFORMATION
  // ==========================================

  Widget _buildPersonalInformation() {
    return _card([
      _infoTile(
        icon: Icons.person_outline,
        label: 'Full Name',
        value: _user!.fullName,
      ),

      const Divider(
        height: 1,
        indent: 18,
        endIndent: 18,
      ),

      _infoTile(
        icon: Icons.email_outlined,
        label: 'Email Address',
        value: _user!.email,
      ),

      const Divider(
        height: 1,
        indent: 18,
        endIndent: 18,
      ),

      _infoTile(
        icon: Icons.phone_outlined,
        label: 'Mobile Number',
        value: _user!.phone,
      ),

      const Divider(
        height: 1,
        indent: 18,
        endIndent: 18,
      ),

      _infoTile(
        icon: Icons.badge_outlined,
        label: 'Account Type',
        value: 'Customer',
      ),
    ]);
  }

  // ==========================================
  // LOGOUT BUTTON
  // ==========================================

  Widget _buildLogoutButton() {
    return _card([
      ListTile(
        enabled: !_isLoggingOut,

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 6,
        ),

        leading: Container(
          padding: const EdgeInsets.all(10),

          decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(10),
          ),

          child: const Icon(
            Icons.logout,
            color: Colors.red,
          ),
        ),

        title: Text(
          _isLoggingOut ? 'Logging out...' : 'Logout',

          style: const TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.w600,
          ),
        ),

        subtitle: const Text(
          'Sign out of your account',
          style: TextStyle(fontSize: 12),
        ),

        trailing: _isLoggingOut
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.red,
                ),
              )
            : const Icon(
                Icons.chevron_right,
                color: Colors.red,
              ),

        onTap: _isLoggingOut ? null : _logout,
      ),
    ]);
  }

  // ==========================================
  // SECTION TITLE
  // ==========================================

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 12,
        left: 2,
      ),

      child: Text(
        title,

        style: const TextStyle(
          color: primaryColor,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ==========================================
  // MAIN PROFILE CONTENT
  // ==========================================

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      );
    }

    if (_error != null || _user == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.grey,
            ),

            const SizedBox(height: 12),

            Text(
              _error ?? 'Profile unavailable',
            ),

            TextButton(
              onPressed: _loadProfile,
              child: const Text('Retry'),
            ),

            TextButton(
              onPressed: _isLoggingOut ? null : _logout,
              child: Text(
                _isLoggingOut ? 'Logging out...' : 'Logout',
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: primaryColor,

      onRefresh: () async {
        if (!_isLoggingOut) {
          await _loadProfile();
        }
      },

      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),

        padding: const EdgeInsets.all(18),

        children: [
          _buildProfileHeader(),

          const SizedBox(height: 26),

          _sectionTitle('Personal Information'),

          _buildPersonalInformation(),

          const SizedBox(height: 26),

          _sectionTitle('Account'),

          _buildLogoutButton(),

          const SizedBox(height: 35),

          const Center(
            child: Text(
              'StockFarm',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ),

          const SizedBox(height: 5),

          const Center(
            child: Text(
              'Connecting Farms and Customers',
              style: TextStyle(
                color: Colors.black45,
                fontSize: 12,
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      width: double.infinity,

      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              20, 20, 16, 8,
            ),

            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        'My Profile',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),

                      SizedBox(height: 5),

                      Text(
                        'Manage your account',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

                IconButton(
                  onPressed: _isLoading || _isLoggingOut
                      ? null
                      : _loadProfile,

                  icon: const Icon(
                    Icons.refresh,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }
}
