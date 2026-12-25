
import 'package:flutter/material.dart';

import '../../../auth/models/user_model.dart';
import '../../verification/presentation/verification_page.dart';
import '../../verification/services/verification_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';

class FarmerHomePage extends StatelessWidget {
  final UserModel user;
  final ApiClient apiClient;

  const FarmerHomePage({
    super.key,
    required this.user,
    required this.apiClient,
  });

  static const primaryColor = Color(0xFF214D35);
  static const backgroundColor = Color(0xFFF7F7EE);
  static const lightGreen = Color(0xFFE5EDDE);
  static const secondaryText = Color(0xFF68776B);

  // Navigate to farmer verification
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

  // Welcome section
  Widget _buildWelcome() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome back,',
                style: TextStyle(
                  fontSize: 14,
                  color: secondaryText,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                user.fullName,
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                  height: 1.2,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Grow better. Earn together.',
                style: TextStyle(
                  fontSize: 13,
                  color: secondaryText,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            color: lightGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person_outline_rounded,
            color: primaryColor,
            size: 29,
          ),
        ),
      ],
    );
  }

  // Main agricultural banner
  Widget _buildBanner() {
    return Container(
      height: 220,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/hero.avif',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) {
              return const ColoredBox(
                color: primaryColor,
              );
            },
          ),

          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x10214D35),
                  Color(0xF0193D2B),
                ],
              ),
            ),
          ),

          const Positioned(
            left: 20,
            right: 20,
            bottom: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your farm.\nYour future.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 29,
                    fontWeight: FontWeight.bold,
                    height: 1.15,
                  ),
                ),

                SizedBox(height: 10),

                Text(
                  'Connect with customers and grow your '
                  'farming business with StockFarm.',
                  style: TextStyle(
                    color: Color(0xFFE5EDDE),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Section heading
  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: primaryColor,
      ),
    );
  }

  // Farmer verification card
  Widget _buildVerificationCard(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openVerification(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: lightGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: primaryColor,
                  size: 26,
                ),
              ),

              const SizedBox(width: 14),

              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Farmer verification',
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    SizedBox(height: 5),

                    Text(
                      'Manage your verification profile',
                      style: TextStyle(
                        fontSize: 12,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.chevron_right_rounded,
                color: primaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Farming feature card
  Widget _featureCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE6E9E1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: primaryColor,
              size: 24,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              color: primaryColor,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            description,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  // Farming journey cards
  Widget _buildFeatures() {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _featureCard(
                icon: Icons.landscape_outlined,
                title: 'Register your farm',
                description: 'Add your agricultural land.',
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: _featureCard(
                icon: Icons.grass_rounded,
                title: 'List your crops',
                description: 'Sell future harvest shares.',
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _featureCard(
                icon: Icons.eco_outlined,
                title: 'Share updates',
                description: 'Keep customers informed.',
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: _featureCard(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Grow your earnings',
                description: 'Track sales and revenue.',
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Individual farming journey step
  Widget _journeyStep({
    required String number,
    required String title,
    required String description,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: lightGreen,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              number,
              style: const TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: primaryColor,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  description,
                  style: const TextStyle(
                    color: secondaryText,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // How StockFarm works
  Widget _buildJourney() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _journeyStep(
            number: '01',
            title: 'Get verified',
            description: 'Build trust with your customers.',
          ),

          const Divider(color: Color(0xFFEEF0EB)),

          _journeyStep(
            number: '02',
            title: 'Publish your harvest',
            description: 'Offer shares of your future crops.',
          ),

          const Divider(color: Color(0xFFEEF0EB)),

          _journeyStep(
            number: '03',
            title: 'Cultivate and update',
            description: 'Share your progress with customers.',
          ),

          const Divider(color: Color(0xFFEEF0EB)),

          _journeyStep(
            number: '04',
            title: 'Harvest and deliver',
            description: 'Complete orders and earn revenue.',
          ),
        ],
      ),
    );
  }

  // Farmer guidance
  Widget _buildTip() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: primaryColor,
            size: 26,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Farmer's tip",
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                SizedBox(height: 6),

                Text(
                  'Regular cultivation photographs help '
                  'build customer confidence and transparency.',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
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
          16, 18, 16, 28,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcome(),

            const SizedBox(height: 22),

            _buildBanner(),

            const SizedBox(height: 20),

            _buildVerificationCard(context),

            const SizedBox(height: 26),

            _sectionTitle('Your farming journey'),

            const SizedBox(height: 14),

            _buildFeatures(),

            const SizedBox(height: 26),

            _sectionTitle('How StockFarm works'),

            const SizedBox(height: 14),

            _buildJourney(),

            const SizedBox(height: 20),

            _buildTip(),

            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
