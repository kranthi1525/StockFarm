
import 'package:flutter/material.dart';

import '../../../auth/models/user_model.dart';
import '../../verification/presentation/verification_page.dart';
import '../../verification/services/verification_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../shared/widgets/logout_button.dart';

class FarmerProfilePage extends StatelessWidget {
  final UserModel user;
  final ApiClient apiClient;

  const FarmerProfilePage({
    super.key,
    required this.user,
    required this.apiClient
  });

  static const primaryColor = Color(0xFF214D35);
  static const backgroundColor = Color(0xFFF7F7EE);
  static const lightGreen = Color(0xFFE5EDDE);
  static const secondaryText = Color(0xFF68776B);

  // Generate initials from the farmer's name.
  String get _initials {
    final names = user.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((name) => name.isNotEmpty)
        .toList();

    if (names.isEmpty) return 'F';

    if (names.length == 1) {
      return names.first[0].toUpperCase();
    }

    return '${names.first[0]}${names.last[0]}'
        .toUpperCase();
  }

  // Open existing verification module.
  void _openVerification(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VerificationPage(
          verificationService: VerificationService(
            apiClient,
            TokenStorage(),
          ),
        ),
      ),
    );
  }

  // Logout confirmation dialog.
  Future<void> _confirmLogout(
    BuildContext context,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Sign out?'),
        content: const Text(
          'Are you sure you want to sign out '
          'of your StockFarm account?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text(
              'Cancel',
              style: TextStyle(color: primaryColor),
            ),
          ),

          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Sign out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      LogoutButton();
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to sign out. Please try again.',
          ),
        ),
      );
    }
  }

  // Profile header.
  Widget _buildProfileHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 28,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF315F44),
            Color(0xFF193D2B),
          ],
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: lightGreen,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 3,
              ),
            ),
            child: Text(
              _initials,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            user.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'StockFarm Farmer',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFFDCEAD5),
            ),
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.eco_outlined,
                  size: 17,
                  color: Colors.white,
                ),

                SizedBox(width: 7),

                Text(
                  'Farmer account',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Section heading.
  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: primaryColor,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  // Common white card.
  Widget _card(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE6E9E1),
        ),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  // Common icon container.
  Widget _iconBox(IconData icon) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        size: 23,
        color: primaryColor,
      ),
    );
  }

  // Personal information row.
  Widget _informationRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          _iconBox(icon),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: secondaryText,
                  ),
                ),

                const SizedBox(height: 5),

                SelectableText(
                  value.isEmpty ? 'Not available' : value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF263B2C),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return const Divider(
      height: 20,
      color: Color(0xFFEDF0EB),
    );
  }

  // Farmer's actual account details.
  Widget _buildPersonalInformation() {
    return _card([
      _informationRow(
        icon: Icons.person_outline_rounded,
        label: 'Full name',
        value: user.fullName,
      ),

      _divider(),

      _informationRow(
        icon: Icons.email_outlined,
        label: 'Email address',
        value: user.email,
      ),

      _divider(),

      _informationRow(
        icon: Icons.phone_outlined,
        label: 'Mobile number',
        value: user.phone,
      ),

      _divider(),

      _informationRow(
        icon: Icons.shield_outlined,
        label: 'Account type',
        value: 'Farmer',
      ),
    ]);
  }

  // Clickable account management option.
  Widget _accountOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 8,
          ),
          child: Row(
            children: [
              _iconBox(icon),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: primaryColor,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.chevron_right_rounded,
                color: secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // About application.
  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'StockFarm',
      applicationVersion: '1.0 MVP',
      applicationIcon: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: lightGreen,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          Icons.eco_rounded,
          color: primaryColor,
          size: 30,
        ),
      ),
      children: const [
        Text(
          'StockFarm connects farmers and customers '
          'through a transparent future harvest '
          'marketplace.',
        ),

        SizedBox(height: 12),

        Text(
          'Farmers can list crop shares, share cultivation '
          'updates and manage verified harvest deliveries.',
        ),

        SizedBox(height: 12),

        Text('Grow together. Prosper together.'),
      ],
    );
  }

  // Account management section.
  Widget _buildAccountManagement(
    BuildContext context,
  ) {
    return _card([
      _accountOption(
        icon: Icons.verified_user_outlined,
        title: 'Farmer verification',
        subtitle: 'View your application and documents',
        onTap: () => _openVerification(context),
      ),

      _divider(),

      _accountOption(
        icon: Icons.info_outline_rounded,
        title: 'About StockFarm',
        subtitle: 'Learn about our platform',
        onTap: () => _showAbout(context),
      ),
    ]);
  }

  // Sign out button.
  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _confirmLogout(context),
        icon: const Icon(Icons.logout_rounded),
        label: const Text(
          'Sign out',
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red.shade700,
          backgroundColor: Colors.white,
          minimumSize: const Size(0, 54),
          side: BorderSide(
            color: Colors.red.shade100,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  // Application footer.
  Widget _buildFooter() {
    return const Center(
      child: Column(
        children: [
          Icon(
            Icons.eco_rounded,
            color: primaryColor,
            size: 28,
          ),

          SizedBox(height: 6),

          Text(
            'StockFarm',
            style: TextStyle(
              color: primaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          SizedBox(height: 5),

          Text(
            'Grow together. Prosper together.',
            style: TextStyle(
              color: secondaryText,
              fontSize: 12,
            ),
          ),

          SizedBox(height: 8),

          Text(
            'Version 1.0 · MVP',
            style: TextStyle(
              color: secondaryText,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          16, 18, 16, 30,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileHeader(),

            const SizedBox(height: 26),

            _sectionTitle('Personal information'),

            const SizedBox(height: 14),

            _buildPersonalInformation(),

            const SizedBox(height: 26),

            _sectionTitle('Account management'),

            const SizedBox(height: 14),

            _buildAccountManagement(context),

            const SizedBox(height: 24),

            _buildLogoutButton(context),

            const SizedBox(height: 30),

            _buildFooter(),
          ],
        ),
      ),
    );
  }
}
