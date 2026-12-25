import 'package:flutter/material.dart';

import '../../models/marketplace_listing_model.dart';
import '../../services/marketplace_service.dart';

import '../pages/marketplace_details_page.dart';

import 'marketplace_crop_card.dart';


class FeaturedCropsSection extends StatefulWidget {
  final MarketplaceService service;

  final VoidCallback onViewAll;

  const FeaturedCropsSection({
    super.key,
    required this.service,
    required this.onViewAll,
  });

  @override
  State<FeaturedCropsSection> createState() =>
      _FeaturedCropsSectionState();
}


class _FeaturedCropsSectionState
    extends State<FeaturedCropsSection> {

  late Future<MarketplacePageModel> _listingsFuture;

  static const Color primaryColor =
      Color(0xFF214D35);

  @override
  void initState() {
    super.initState();

    _loadListings();
  }

  void _loadListings() {
    _listingsFuture = widget.service.getListings(
      page: 1,

      perPage: 3,
    );
  }

  Future<void> _openDetails(
    MarketplaceListingModel listing,
  ) async {
    await Navigator.push(
      context,

      MaterialPageRoute(
        builder: (context) {
          return MarketplaceDetailsPage(
            listingId: listing.listingId,

            service: widget.service,
          );
        },
      ),
    );

    if (!mounted) return;

    setState(_loadListings);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [

        Row(
          children: [

            const Expanded(
              child: Text(
                'Available Crops',

                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ),

            IconButton(
              tooltip: 'Refresh crops',

              onPressed: () {
                setState(_loadListings);
              },

              icon: const Icon(
                Icons.refresh,
                color: primaryColor,
              ),
            ),

            TextButton(
              onPressed: widget.onViewAll,

              child: const Text('View All'),
            ),

          ],
        ),

        const SizedBox(height: 10),

        FutureBuilder<MarketplacePageModel>(
          future: _listingsFuture,

          builder: (context, snapshot) {

            if (
              snapshot.connectionState ==
              ConnectionState.waiting
            ) {
              return const Padding(
                padding: EdgeInsets.all(32),

                child: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (
              snapshot.hasError ||
              !snapshot.hasData
            ) {
              return Center(
                child: Column(
                  children: [

                    const Text(
                      'Unable to load available crops.',
                    ),

                    TextButton(
                      onPressed: () {
                        setState(_loadListings);
                      },

                      child: const Text('Retry'),
                    ),

                  ],
                ),
              );
            }

            final listings =
                snapshot.data!.listings;

            if (listings.isEmpty) {
              return Container(
                width: double.infinity,

                padding: const EdgeInsets.all(24),

                decoration: BoxDecoration(
                  color: Colors.white,

                  borderRadius:
                      BorderRadius.circular(16),
                ),

                child: Column(
                  children: [

                    const Icon(
                      Icons.agriculture_outlined,
                      size: 48,
                      color: primaryColor,
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'No crops currently available',
                    ),

                    const SizedBox(height: 8),

                    OutlinedButton(
                      onPressed: widget.onViewAll,

                      child: const Text(
                        'Browse Marketplace',
                      ),
                    ),

                  ],
                ),
              );
            }

            return Column(
              children: listings.map((listing) {
                return Padding(
                  key: ValueKey(listing.listingId),

                  padding:
                      const EdgeInsets.only(bottom: 16),

                  child: MarketplaceCropCard(
                    listing: listing,

                    service: widget.service,

                    onTap: () => _openDetails(listing),
                  ),
                );
              }).toList(),
            );
          },
        ),

      ],
    );
  }
}