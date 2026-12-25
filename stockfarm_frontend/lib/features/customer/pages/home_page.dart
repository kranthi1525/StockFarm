
import 'package:flutter/material.dart';

class HomePage extends StatefulWidget {
  final VoidCallback onExplore;

  const HomePage({
    super.key,
    required this.onExplore,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const Color primaryColor = Color(0xFF214D35);
  static const Color darkGreen = Color(0xFF193D2B);
  static const Color backgroundColor = Color(0xFFF7F7EE);
  static const Color lightGreen = Color(0xFFE5EDDE);
  static const Color secondaryText = Color(0xFF68776B);

  VoidCallback get onExplore => widget.onExplore;

  // ==============================
  // HEADER
  // ==============================

  Widget _buildHeader() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'StockFarm',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  color: primaryColor,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'A little closer to nature.',
                style: TextStyle(
                  fontSize: 14,
                  color: secondaryText,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            color: lightGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.eco_outlined,
            color: primaryColor,
            size: 29,
          ),
        ),
      ],
    );
  }

  // ==============================
  // HERO BANNER
  // ==============================

  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: darkGreen,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 175,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/hero.avif',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) {
                    return const ColoredBox(
                      color: primaryColor,
                      child: Icon(
                        Icons.landscape_outlined,
                        size: 70,
                        color: lightGreen,
                      ),
                    );
                  },
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        darkGreen,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              22, 0, 22, 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'A NEW WAY TO BUY YOUR FOOD',
                  style: TextStyle(
                    color: Color(0xFFC9DBBA),
                    fontSize: 10,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 12),

                const Text(
                  'Own a share.\nGrow with nature.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                  ),
                ),

                const SizedBox(height: 12),

                const Text(
                  'Support real farmers today and receive '
                  'your share of the harvest tomorrow.',
                  style: TextStyle(
                    color: Color(0xFFDCEAD5),
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onExplore,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: darkGreen,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        Text(
                          'Explore crops',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 10),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 19,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================
  // TRUST INDICATORS
  // ==============================

  Widget _trustItem(IconData icon, String title) {
    return Expanded(
      child: Column(
        children: [
          Icon(
            icon,
            color: primaryColor,
            size: 27,
          ),
          const SizedBox(height: 9),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: primaryColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          _trustItem(
            Icons.verified_user_outlined,
            'Verified farms',
          ),
          Container(
            width: 1,
            height: 36,
            color: const Color(0xFFD9E1D4),
          ),
          _trustItem(
            Icons.eco_outlined,
            'Crop tracking',
          ),
          Container(
            width: 1,
            height: 36,
            color: const Color(0xFFD9E1D4),
          ),
          _trustItem(
            Icons.handshake_outlined,
            'Direct sourcing',
          ),
        ],
      ),
    );
  }

  // ==============================
  // SEARCH BAR
  // ==============================

  Widget _buildSearchBar() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onExplore,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFE3E8DF),
            ),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.search_rounded,
                color: secondaryText,
                size: 24,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Discover crops and farms',
                  style: TextStyle(
                    fontSize: 13,
                    color: secondaryText,
                  ),
                ),
              ),
              Icon(
                Icons.tune_rounded,
                color: primaryColor,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==============================
  // SECTION HEADING
  // ==============================

  Widget _sectionHeading(
    String title, {
    bool showViewAll = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: primaryColor,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
        ),
        if (showViewAll)
          TextButton(
            onPressed: onExplore,
            style: TextButton.styleFrom(
              foregroundColor: primaryColor,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'View all',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 15,
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ==============================
  // CROP CATEGORIES
  // ==============================

  Widget _categoryItem(
    String name,
    String emoji,
    Color color,
  ) {
    return InkWell(
      onTap: onExplore,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(19),
            ),
            child: Text(
              emoji,
              style: const TextStyle(fontSize: 30),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            name,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategories() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(
          'Explore harvests',
          showViewAll: true,
        ),

        const Text(
          'Find something you would love to grow.',
          style: TextStyle(
            color: secondaryText,
            fontSize: 12,
          ),
        ),

        const SizedBox(height: 16),

        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 16,
          mainAxisExtent: 100,
          children: [
            _categoryItem(
              'Cereals',
              '🌾',
              const Color(0xFFF0E7CE),
            ),
            _categoryItem(
              'Vegetables',
              '🥬',
              const Color(0xFFE0ECD7),
            ),
            _categoryItem(
              'Fruits',
              '🥭',
              const Color(0xFFF5E8CC),
            ),
            _categoryItem(
              'Pulses',
              '🫘',
              const Color(0xFFECE1D7),
            ),
            _categoryItem(
              'Oilseeds',
              '🥜',
              const Color(0xFFF1E6D4),
            ),
            _categoryItem(
              'Spices',
              '🌶️',
              const Color(0xFFF2DFD6),
            ),
            _categoryItem(
              'Millets',
              '🌱',
              const Color(0xFFE6ECD7),
            ),
            _categoryItem(
              'Others',
              '🌿',
              const Color(0xFFDFE9DB),
            ),
          ],
        ),
      ],
    );
  }

  // ==============================
  // MARKETPLACE DISCOVERY
  // ==============================

  Widget _buildMarketplaceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading('Discover your next harvest'),

        const SizedBox(height: 6),

        const Text(
          'A meaningful connection with the food you eat.',
          style: TextStyle(
            fontSize: 12,
            color: secondaryText,
          ),
        ),

        const SizedBox(height: 16),

        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onExplore,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 165,
                  child: Image.asset(
                    'assets/images/cstomerbanner.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return const ColoredBox(
                        color: lightGreen,
                        child: Icon(
                          Icons.agriculture_outlined,
                          color: primaryColor,
                          size: 65,
                        ),
                      );
                    },
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'From real farms to your home',
                        style: TextStyle(
                          color: primaryColor,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Discover available harvest shares '
                        'from farmers on StockFarm.',
                        style: TextStyle(
                          fontSize: 13,
                          color: secondaryText,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 16),

                      const Divider(
                        color: Color(0xFFEDF0EB),
                      ),

                      const SizedBox(height: 6),

                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Browse marketplace',
                              style: TextStyle(
                                fontSize: 14,
                                color: primaryColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: primaryColor,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==============================
  // HOW STOCKFARM WORKS
  // ==============================

  Widget _journeyStep({
    required String number,
    required String title,
    required String description,
    required IconData icon,
    bool isLast = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: lightGreen,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: const TextStyle(
                color: primaryColor,
                fontSize: 14,
                fontWeight: FontWeight.w700,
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
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: secondaryText,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          Icon(
            icon,
            color: primaryColor,
            size: 23,
          ),
        ],
      ),
    );
  }

  Widget _buildHowItWorks() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading('How it works'),

        const SizedBox(height: 6),

        const Text(
          'Your journey from the farm to your home.',
          style: TextStyle(
            color: secondaryText,
            fontSize: 12,
          ),
        ),

        const SizedBox(height: 16),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFE6E9E1),
            ),
          ),
          child: Column(
            children: [
              _journeyStep(
                number: '01',
                title: 'Choose your crop',
                description:
                    'Explore farms and upcoming harvests.',
                icon: Icons.search_rounded,
              ),

              const Divider(color: Color(0xFFEDF0EB)),

              _journeyStep(
                number: '02',
                title: 'Purchase your share',
                description:
                    'Reserve a portion of the future harvest.',
                icon: Icons.shopping_bag_outlined,
              ),

              const Divider(color: Color(0xFFEDF0EB)),

              _journeyStep(
                number: '03',
                title: 'Watch it grow',
                description:
                    'Follow cultivation updates from your farmer.',
                icon: Icons.eco_outlined,
              ),

              const Divider(color: Color(0xFFEDF0EB)),

              _journeyStep(
                number: '04',
                title: 'Receive your harvest',
                description:
                    'Collect your allocated produce after harvest.',
                icon: Icons.local_shipping_outlined,
                isLast: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==============================
  // TRANSPARENCY NOTICE
  // ==============================

  Widget _buildTransparencyNote() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: primaryColor,
            size: 24,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Growing together, transparently.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Agriculture depends on nature. Your final '
                  'produce quantity is based on the actual '
                  'verified harvest and your purchased shares.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================
  // FOOTER
  // ==============================

  Widget _buildFooter() {
    return const Center(
      child: Column(
        children: [
          Icon(
            Icons.volunteer_activism_outlined,
            color: primaryColor,
            size: 34,
          ),

          SizedBox(height: 12),

          Text(
            'Together, we grow.',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w700,
              color: primaryColor,
              letterSpacing: -0.6,
            ),
          ),

          SizedBox(height: 8),

          Text(
            'Supporting farmers.\nConnecting communities.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: secondaryText,
              fontSize: 13,
              height: 1.6,
            ),
          ),

          SizedBox(height: 16),

          Text(
            'STOCKFARM',
            style: TextStyle(
              color: secondaryText,
              fontSize: 10,
              letterSpacing: 3,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ==============================
  // MAIN PAGE
  // ==============================

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          18, 18, 18, 32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),

            const SizedBox(height: 22),

            _buildHeroBanner(),

            const SizedBox(height: 20),

            _buildTrustSection(),

            const SizedBox(height: 22),

            _buildSearchBar(),

            const SizedBox(height: 26),

            _buildCategories(),

            const SizedBox(height: 28),

            _buildMarketplaceSection(),

            const SizedBox(height: 30),

            _buildHowItWorks(),

            const SizedBox(height: 22),

            _buildTransparencyNote(),

            const SizedBox(height: 34),

            _buildFooter(),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
