import 'package:flutter/material.dart';

import '../../models/marketplace_details_model.dart';
import '../../models/purchase_summary_model.dart';
import '../../services/marketplace_service.dart';
import '../widgets/share_selection_card.dart';
import '../widgets/marketplace_image.dart';

import 'purchase_summary_page.dart';


class MarketplaceDetailsPage extends StatefulWidget {
  final int listingId;

  final MarketplaceService service;

  const MarketplaceDetailsPage({
    super.key,
    required this.listingId,
    required this.service,
  });

  @override
  State<MarketplaceDetailsPage> createState() =>
      _MarketplaceDetailsPageState();
}


class _MarketplaceDetailsPageState extends State<MarketplaceDetailsPage> {

  late Future<MarketplaceDetailsModel> _detailsFuture;

  static const Color primaryColor = Color(0xFF214D35);

  int _selectedShares = 1;

  MarketplaceDetailsModel? _currentDetails;

  bool _isOpeningSummary = false;

  @override
  void initState() {
    super.initState();

    _loadDetails();
  }

  void _loadDetails() {
  _currentDetails = null;

  _detailsFuture = _fetchDetails();
}

Future<void> _openPurchaseSummary() async {
  final details = _currentDetails;

  if (details == null || _isOpeningSummary) {
    return;
  }

  final summary = PurchaseSummaryModel(
    details: details,
    selectedShares: _selectedShares,
  );

  if (!summary.isValid) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Please select a valid number of shares.',
        ),
      ),
    );

    return;
  }

  setState(() {
    _isOpeningSummary = true;
  });

  try {
    await Navigator.push(
      context,

      MaterialPageRoute(
        builder: (context) {
          return PurchaseSummaryPage(
            summary: summary,
            service: widget.service,
          );
        },
      ),
    );

    if (!mounted) return;

    // Refresh availability after returning.

    setState(_loadDetails);

  } finally {

    if (mounted) {
      setState(() {
        _isOpeningSummary = false;
      });
    }
  }
}

Future<MarketplaceDetailsModel> _fetchDetails() async {
  final details = await widget.service.getListing(
    listingId: widget.listingId,
  );

  if (mounted) {
    final minimum = details.minimumShares < 1
        ? 1
        : details.minimumShares;

    final maximum =
        details.maximumShares <
                details.listing.availableShares
            ? details.maximumShares
            : details.listing.availableShares;

    setState(() {
      _currentDetails = details;

      _selectedShares = maximum >= minimum
          ? _selectedShares
              .clamp(minimum, maximum)
              .toInt()
          : 0;
    });
  }

  return details;
}


Widget _buildPurchaseBar() {
  final details = _currentDetails;

  if (details == null) {
    return const SizedBox.shrink();
  }

  final summary = PurchaseSummaryModel(
    details: details,
    selectedShares: _selectedShares,
  );

  return SafeArea(
    child: Container(
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        12,
      ),

      decoration: BoxDecoration(
        color: Colors.white,

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.06,
            ),

            blurRadius: 12,

            offset: const Offset(0, -3),
          ),
        ],
      ),

      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,

              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                const Text(
                  'Purchase subtotal',

                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),

                Text(
                  summary.isValid
                      ? summary.formattedSubtotal
                      : 'Unavailable',

                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
          ),

          ElevatedButton(
            onPressed:
                summary.isValid &&
                !_isOpeningSummary
                    ? _openPurchaseSummary
                    : null,

            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,

              padding: const EdgeInsets.symmetric(
                horizontal: 22,
                vertical: 15,
              ),

              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(12),
              ),
            ),

            child: const Text(
              'Review Purchase',
            ),
          ),
        ],
      ),
    ),
  );
}


  Widget _information(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 10,
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,

              textAlign: TextAlign.end,

              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

        ],
      ),
    );
  }

  Widget _buildCultivationInformation(
  MarketplaceDetailsModel details,
) {
  final listing = details.listing;

  final progress = details.latestProgress;

  return Container(
    padding: const EdgeInsets.all(18),

    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),

    child: Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        const Text(
          'Cultivation Progress',

          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),

        const SizedBox(height: 12),

        _information(
          'Current status',
          listing.cultivationStatus
              .replaceAll('_', ' '),
        ),

        if (progress != null) ...[
          const SizedBox(height: 12),

          Row(
            children: [
              const Expanded(
                child: Text('Reported progress'),
              ),

              Text(
                '$progress%',
                style: const TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          ClipRRect(
            borderRadius:
                BorderRadius.circular(10),

            child: LinearProgressIndicator(
              value: (progress / 100)
                  .clamp(0.0, 1.0)
                  .toDouble(),

              minHeight: 9,

              color: primaryColor,

              backgroundColor:
                  const Color(0xFFE0EAD8),
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Progress reported by the farmer.',

            style: TextStyle(
              fontSize: 11,
              color: Colors.grey,
            ),
          ),
        ],

        const Divider(height: 30),

        _information(
          'Cultivation start date',
          listing.cultivationStartDate,
        ),

        _information(
          'Expected harvest date',
          listing.expectedHarvestDate,
        ),

        _information(
          'Irrigation method',
          details.irrigationType ??
              'Not specified',
        ),

        _information(
          'Soil type',
          details.soilType ??
              'Not specified',
        ),

        const Divider(height: 28),

        Row(
          children: [
            const Icon(
              Icons.history,
              color: primaryColor,
            ),

            const SizedBox(width: 8),

            Expanded(
              child: Text(
                '${details.totalUpdates} '
                'cultivation updates published',
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

  Widget _buildDetails(
    MarketplaceDetailsModel details,
  ) {
    final listing = details.listing;

    return ListView(
      padding: const EdgeInsets.all(16),

      children: [

        ClipRRect(
          borderRadius: BorderRadius.circular(18),

          child: SizedBox(
            height: 230,

            child: details.images.isEmpty
                ? MarketplaceImage(
                    imageId: listing.coverImageId,
                    service: widget.service,
                    height: 230,
                  )
                : PageView.builder(
                    itemCount: details.images.length,

                    itemBuilder: (context, index) {
                      return MarketplaceImage(
                        key: ValueKey(
                          details.images[index].id,
                        ),

                        imageId:
                            details.images[index].id,

                        service: widget.service,

                        height: 230,
                      );
                    },
                  ),
          ),
        ),

        const SizedBox(height: 20),

        Text(
          listing.listingTitle,

          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),

        const SizedBox(height: 8),

        Text(listing.farmName),

        const SizedBox(height: 6),

        Text(
          listing.location,
          style: const TextStyle(
            color: Colors.grey,
          ),
        ),

        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(18),

          decoration: BoxDecoration(
            color: Colors.white,

            borderRadius:
                BorderRadius.circular(16),
          ),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              const Text(
                'Crop Information',

                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),

              const SizedBox(height: 12),

              _information(
                'Farmer',
                listing.farmerName,
              ),

              _information(
                'Farming method',
                listing.farmingMethod,
              ),

              _information(
                'Cultivation area',
                '${details.cultivationArea} '
                '${details.landAreaUnit}',
              ),

              _information(
                'Expected yield',
                '${listing.expectedYieldKg} kg',
              ),

              _information(
                'Expected harvest',
                listing.expectedHarvestDate,
              ),

              _information(
                'Cultivation status',
                listing.cultivationStatus
                    .replaceAll('_', ' '),
              ),

              if (details.description != null) ...[

                const Divider(),

                Text(details.description!),

              ],

            ],
          ),
        ),

        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(18),

          decoration: BoxDecoration(
            color: Colors.white,

            borderRadius:
                BorderRadius.circular(16),
          ),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              const Text(
                'Share Information',

                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),

              const SizedBox(height: 12),

              _information(
                'Price per share',
                listing.formattedPrice,
              ),

              _information(
                'Total shares',
                '${listing.totalShares}',
              ),

              _information(
                'Available shares',
                '${listing.availableShares}',
              ),

              _information(
                'Estimated quantity/share',
                listing.formattedQuantity,
              ),

              _information(
                'Purchase deadline (IST)',
                listing.purchaseDeadline,
              ),

              const Divider(),

              Text(
                details.yieldNotice,

                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  height: 1.5,
                ),
              ),

            ],
          ),
        ),
        const SizedBox(height: 16),

        _buildCultivationInformation(details),

        const SizedBox(height: 16),

        ShareSelectionCard(
          details: details,

          selectedShares: _selectedShares,

          onChanged: (value) {
            setState(() {
              _selectedShares = value;
            });
          },
        ),

        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7EE),

      appBar: AppBar(
        title: const Text('Crop Details'),

        backgroundColor:
            const Color(0xFFF7F7EE),
      ),

      bottomNavigationBar: _buildPurchaseBar(),

      body: FutureBuilder<MarketplaceDetailsModel>(
        future: _detailsFuture,

        builder: (context, snapshot) {

          if (
            snapshot.connectionState ==
            ConnectionState.waiting
          ) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (
            snapshot.hasError ||
            !snapshot.hasData
          ) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [

                    const Icon(
                      Icons.error_outline,
                      size: 48,
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Unable to load crop details',
                    ),

                    const SizedBox(height: 8),

                    Text(
                      snapshot.error?.toString() ?? '',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 12),

                    OutlinedButton(
                      onPressed: () {
                        setState(_loadDetails);
                      },

                      child: const Text('Try Again'),
                    ),

                  ],
                ),
              ),
            );
          }

          return _buildDetails(snapshot.data!);
        },
      ),
    );
  }
}