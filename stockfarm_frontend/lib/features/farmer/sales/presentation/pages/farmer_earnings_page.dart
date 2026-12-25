
import 'package:flutter/material.dart';

import '../../models/farmer_earnings_model.dart';
import '../../models/crop_sales_model.dart';

import '../../services/farmer_sales_service.dart';

import '../widgets/earnings_summary_card.dart';
import '../widgets/crop_sales_card.dart';

import 'crop_sales_details_page.dart';
import 'farmer_wallet_page.dart';

class FarmerEarningsPage extends StatefulWidget {
  final FarmerSalesService service;

  const FarmerEarningsPage({
    super.key,
    required this.service,
  });

  @override
  State<FarmerEarningsPage> createState() =>
      _FarmerEarningsPageState();
}

class _FarmerEarningsPageState
    extends State<FarmerEarningsPage> {

  static const primaryColor = Color(0xFF214D35);
  static const backgroundColor = Color(0xFFF7F7EE);

  FarmerEarningsModel? _earnings;

  final List<CropSalesModel> _listings = [];

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;

  int _currentPage = 1;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    if (_isLoadingMore) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<Object>([
        widget.service.getEarnings(),

        widget.service.getCropSales(page: 1),
      ]);

      final earnings =
          results[0] as FarmerEarningsModel;

      final cropSales =
          results[1] as CropSalesPageModel;

      if (!mounted) return;

      setState(() {
        _earnings = earnings;

        _listings
          ..clear()
          ..addAll(cropSales.listings);

        _currentPage = cropSales.currentPage;
        _hasMore = cropSales.hasMore;
      });
    } catch (e) {
      if (!mounted) return;

      debugPrint('Earnings dashboard error: $e');

      setState(() {
        _error = 'Unable to retrieve earnings';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading ||
        _isLoadingMore ||
        !_hasMore) {
      return;
    }

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final result = await widget.service.getCropSales(
        page: _currentPage + 1,
      );

      if (!mounted) return;

      final existingIds =
          _listings.map((item) => item.listingId).toSet();

      setState(() {
        _listings.addAll(
          result.listings.where(
            (item) =>
                !existingIds.contains(item.listingId),
          ),
        );

        _currentPage = result.currentPage;
        _hasMore = result.hasMore;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load more listings'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _openCropSales(
    CropSalesModel crop,
  ) async {
    await Navigator.push(
      context,

      MaterialPageRoute(
        builder: (_) => CropSalesDetailsPage(
          crop: crop,
          service: widget.service,
        ),
      ),
    );

    if (mounted) {
      await _loadDashboard();
    }
  }

  Widget _metricCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Icon(
              icon,
              color: primaryColor,
              size: 25,
            ),

            const SizedBox(height: 14),

            Text(
              title,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              value,
              style: const TextStyle(
                fontSize: 26,
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetrics() {
    final earnings = _earnings!;

    return Column(
      children: [
        Row(
          children: [
            _metricCard(
              'Confirmed orders',
              '${earnings.confirmedOrders}',
              Icons.shopping_bag_outlined,
            ),

            const SizedBox(width: 12),

            _metricCard(
              'Shares sold',
              '${earnings.totalSharesSold}',
              Icons.grass,
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            _metricCard(
              'Customers',
              '${earnings.totalCustomers}',
              Icons.people_outline,
            ),

            const SizedBox(width: 12),

            _metricCard(
              'Crops with sales',
              '${earnings.cropsWithSales}',
              Icons.agriculture_outlined,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSettlementNotice() {
    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFFDCEAD5),
        borderRadius: BorderRadius.circular(14),
      ),

      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.verified_user_outlined,
            color: primaryColor,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Text(
              'Farmer settlements are subject to verified '
              'harvest, delivery confirmation and applicable '
              'purchase conditions. Test payments do not '
              'represent real transferable funds.',

              style: TextStyle(
                color: primaryColor,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        20, 20, 16, 12,
      ),

      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'My Earnings',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                SizedBox(height: 5),

                Text(
                  'Sales and settlement overview',
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            tooltip: 'Open wallet',
            icon: const Icon(Icons.account_balance_wallet_outlined, color: primaryColor),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => FarmerWalletPage(service: widget.service)));
              if (mounted) await _loadDashboard();
            },
          ),
          IconButton(
            onPressed: _isLoading || _isLoadingMore
                ? null
                : _loadDashboard,

            icon: const Icon(
              Icons.refresh,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null || _earnings == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const Icon(
              Icons.error_outline,
              size: 45,
            ),

            const SizedBox(height: 12),

            Text(
              _error ?? 'Earnings unavailable',
            ),

            TextButton(
              onPressed: _loadDashboard,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDashboard,

      child: ListView.builder(
        physics:
            const AlwaysScrollableScrollPhysics(),

        padding: const EdgeInsets.all(16),

        itemCount: _listings.length + 2,

        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                EarningsSummaryCard(
                  earnings: _earnings!,
                ),

                const SizedBox(height: 16),

                _buildMetrics(),

                const SizedBox(height: 16),

                _buildSettlementNotice(),

                const SizedBox(height: 26),

                const Text(
                  'Crop-wise Sales',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 16),

                if (_listings.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),

                    child: Center(
                      child: Text(
                        'No crop listings available.',
                      ),
                    ),
                  ),
              ],
            );
          }

          if (index == _listings.length + 1) {
            return _hasMore
                ? TextButton(
                    onPressed: _isLoadingMore
                        ? null
                        : _loadMore,

                    child: Text(
                      _isLoadingMore
                          ? 'Loading...'
                          : 'Load More Crops',
                    ),
                  )
                : const SizedBox(height: 20);
          }

          final crop = _listings[index - 1];

          return CropSalesCard(
            key: ValueKey(crop.listingId),
            crop: crop,
            onTap: () => _openCropSales(crop),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,

      child: Column(
        children: [
          _buildHeader(),

          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }
}
