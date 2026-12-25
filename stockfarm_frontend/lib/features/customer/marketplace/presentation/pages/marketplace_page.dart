import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/marketplace_listing_model.dart';
import '../../models/marketplace_filter_model.dart';
import '../../services/marketplace_service.dart';

import '../widgets/marketplace_crop_card.dart';
import '../widgets/marketplace_filter_sheet.dart';

import 'marketplace_details_page.dart';


class MarketplacePage extends StatefulWidget {
  final MarketplaceService service;

  const MarketplacePage({
    super.key,
    required this.service,
  });

  @override
  State<MarketplacePage> createState() =>
      _MarketplacePageState();
}


class _MarketplacePageState
    extends State<MarketplacePage> {

  static const Color primaryColor =
      Color(0xFF214D35);

  static const Color backgroundColor =
      Color(0xFFF7F7EE);

  final TextEditingController _searchController =
      TextEditingController();

  Timer? _searchDebounce;

  MarketplaceFilterModel _filters =
      const MarketplaceFilterModel();

  List<MarketplaceListingModel> _listings = [];

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isOpeningFilters = false;

  bool _hasMore = false;

  String? _error;

  int _currentPage = 1;
  int _totalListings = 0;

  int _requestVersion = 0;


  @override
  void initState() {
    super.initState();

    _loadListings();
  }


  @override
  void dispose() {
    _searchDebounce?.cancel();

    _searchController.dispose();

    super.dispose();
  }


  // Fetch the first page

  Future<void> _loadListings() async {
    final requestVersion = ++_requestVersion;

    setState(() {
      _isLoading = true;

      _isLoadingMore = false;

      _error = null;

      _currentPage = 1;

      _hasMore = false;

      _totalListings = 0;

      _listings = [];
    });

    try {
      final result = await widget.service.getListings(
        filters: _filters,

        page: 1,
      );

      if (
        !mounted ||
        requestVersion != _requestVersion
      ) {
        return;
      }

      setState(() {
        _listings = result.listings;

        _currentPage = result.page;

        _totalListings = result.totalListings;

        _hasMore = result.hasMore;
      });

    } catch (e) {

      if (
        !mounted ||
        requestVersion != _requestVersion
      ) {
        return;
      }

      setState(() {
        _error = e.toString();
      });

    } finally {

      if (
        mounted &&
        requestVersion == _requestVersion
      ) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }


  // Load the next page

  Future<void> _loadMore() async {
    if (
      _isLoading ||
      _isLoadingMore ||
      !_hasMore
    ) {
      return;
    }

    final requestVersion = _requestVersion;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final result = await widget.service.getListings(
        filters: _filters,

        page: _currentPage + 1,
      );

      if (
        !mounted ||
        requestVersion != _requestVersion
      ) {
        return;
      }

      final existingIds = _listings
          .map((item) => item.listingId)
          .toSet();

      setState(() {
        _listings.addAll(
          result.listings.where(
            (item) => existingIds.add(
              item.listingId,
            ),
          ),
        );

        _currentPage = result.page;

        _totalListings = result.totalListings;

        _hasMore = result.hasMore;
      });

    } catch (e) {

      if (
        !mounted ||
        requestVersion != _requestVersion
      ) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
        ),
      );

    } finally {

      if (
        mounted &&
        requestVersion == _requestVersion
      ) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }


  // Search with debounce

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();

    // Invalidate any previous request immediately.

    _requestVersion++;

    setState(() {
      _filters = _filters.copyWith(
        search: value.trim(),
      );

      _isLoading = true;

      _isLoadingMore = false;

      _error = null;

      _hasMore = false;
    });

    _searchDebounce = Timer(
      const Duration(milliseconds: 500),

      () {
        if (!mounted) return;

        _loadListings();
      },
    );
  }


  // Category selection

  void _selectCategory(String category) {
    _searchDebounce?.cancel();

    setState(() {
      _filters = _filters.copyWith(
        category: category,
        search: _searchController.text.trim(),
      );
    });

    _loadListings();
  }


  // Open filter sheet

  Future<void> _openFilters() async {
    if (_isOpeningFilters) return;

    _searchDebounce?.cancel();

    if (_isLoading) {
      _loadListings();
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isOpeningFilters = true;
    });

    try {
      final locations =
          await widget.service.getLocations();

      if (!mounted) return;

      final selectedFilters =
          await showModalBottomSheet<
              MarketplaceFilterModel>(
        context: context,

        isScrollControlled: true,

        showDragHandle: true,

        backgroundColor: Colors.white,

        builder: (context) {
          return MarketplaceFilterSheet(
            initialFilters: _filters,

            locations: locations,
          );
        },
      );

      if (!mounted) return;

      if (selectedFilters != null) {
        setState(() {
          _filters = selectedFilters;
        });

        await _loadListings();
      }

    } catch (e) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
        ),
      );

    } finally {

      if (mounted) {
        setState(() {
          _isOpeningFilters = false;
        });
      }
    }
  }


  // Reset all filters

  void _resetFilters() {
    _searchDebounce?.cancel();

    _searchController.clear();

    setState(() {
      _filters = const MarketplaceFilterModel();
    });

    _loadListings();
  }


  // Open crop details

  Future<void> _openDetails(
    MarketplaceListingModel listing,
  ) async {

    FocusScope.of(context).unfocus();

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

    await _loadListings();
  }


  Widget _buildHeader() {
    return Row(
      children: [

        const Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              Text(
                'Marketplace',

                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),

              SizedBox(height: 4),

              Text(
                'Discover crops from verified farms',

                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                ),
              ),

            ],
          ),
        ),

        IconButton(
          onPressed: _isOpeningFilters
              ? null
              : _openFilters,

          icon: _isOpeningFilters
              ? const SizedBox(
                  height: 22,
                  width: 22,

                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : Badge(
                  isLabelVisible:
                      _filters.activeFilterCount > 0,

                  label: Text(
                    '${_filters.activeFilterCount}',
                  ),

                  child: const Icon(
                    Icons.tune,
                    color: primaryColor,
                  ),
                ),

          style: IconButton.styleFrom(
            backgroundColor:
                const Color(0xFFE0EAD8),
          ),
        ),

      ],
    );
  }


  Widget _buildSearch() {
    return TextField(
      controller: _searchController,

      onChanged: _onSearchChanged,

      textInputAction: TextInputAction.search,

      onSubmitted: (_) {
        _searchDebounce?.cancel();

        _loadListings();
      },

      decoration: InputDecoration(
        hintText: 'Search crops, varieties, farms...',

        hintStyle: const TextStyle(
          fontSize: 13,
        ),

        prefixIcon: const Icon(Icons.search),

        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _searchController.clear();

                  _onSearchChanged('');
                },

                icon: const Icon(Icons.close),
              )
            : null,

        filled: true,

        fillColor: Colors.white,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),

          borderSide: BorderSide.none,
        ),
      ),
    );
  }


  Widget _buildCategories() {
    return SizedBox(
      height: 45,

      child: ListView(
        scrollDirection: Axis.horizontal,

        children: MarketplaceFilterModel
            .categories.entries.map((entry) {

          final selected =
              _filters.category == entry.key;

          return Padding(
            padding: const EdgeInsets.only(right: 8),

            child: ChoiceChip(
              label: Text(entry.value),

              selected: selected,

              showCheckmark: false,

              backgroundColor: Colors.white,

              selectedColor: primaryColor,

              labelStyle: TextStyle(
                color: selected
                    ? Colors.white
                    : primaryColor,
              ),

              side: BorderSide.none,

              onSelected: (_) {
                _selectCategory(entry.key);
              },
            ),
          );

        }).toList(),
      ),
    );
  }


  Widget _buildLocationAndSort() {
    final location = _filters.state.isEmpty
        ? 'All locations'
        : _filters.district.isEmpty
            ? _filters.state
            : '${_filters.district}, ${_filters.state}';

    return Row(
      children: [

        const Icon(
          Icons.location_on_outlined,
          size: 18,
          color: primaryColor,
        ),

        const SizedBox(width: 5),

        Expanded(
          child: InkWell(
            onTap: _isOpeningFilters
                ? null
                : _openFilters,

            child: Text(
              location,

              maxLines: 1,

              overflow: TextOverflow.ellipsis,

              style: const TextStyle(
                color: primaryColor,
                fontSize: 12,
              ),
            ),
          ),
        ),

        const SizedBox(width: 8),

        PopupMenuButton<String>(
          initialValue: _filters.sort,

          onSelected: (value) {
            _searchDebounce?.cancel();

            setState(() {
              _filters = _filters.copyWith(
                sort: value,
              );
            });

            _loadListings();
          },

          itemBuilder: (context) {
            return MarketplaceFilterModel
                .sortOptions.entries.map((entry) {

              return PopupMenuItem<String>(
                value: entry.key,

                child: Text(entry.value),
              );

            }).toList();
          },

          child: Row(
            children: [

              Text(
                MarketplaceFilterModel
                    .sortOptions[_filters.sort] ??
                    'Latest listings',

                style: const TextStyle(
                  fontSize: 12,
                ),
              ),

              const Icon(
                Icons.keyboard_arrow_down,
                size: 18,
              ),

            ],
          ),
        ),

      ],
    );
  }


  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [

            const Icon(
              Icons.search_off_outlined,
              size: 65,
              color: Color(0xFF82A375),
            ),

            const SizedBox(height: 16),

            const Text(
              'No crops found',

              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Try another search or change your filters.',

              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 18),

            OutlinedButton(
              onPressed: _resetFilters,

              child: const Text('Clear Filters'),
            ),

          ],
        ),
      ),
    );
  }


  Widget _buildResults() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [

              const Icon(
                Icons.cloud_off_outlined,
                size: 48,
              ),

              const SizedBox(height: 12),

              const Text(
                'Unable to load marketplace',
              ),

              const SizedBox(height: 8),

              Text(
                _error!,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              OutlinedButton(
                onPressed: _loadListings,

                child: const Text('Try Again'),
              ),

            ],
          ),
        ),
      );
    }

    if (_listings.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadListings,

        child: LayoutBuilder(
          builder: (context, constraints) {
            return ListView(
              physics:
                  const AlwaysScrollableScrollPhysics(),

              children: [
                SizedBox(
                  height: constraints.maxHeight,

                  child: _buildEmptyState(),
                ),
              ],
            );
          },
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadListings,

      child: ListView.separated(
        physics:
            const AlwaysScrollableScrollPhysics(),

        padding: const EdgeInsets.fromLTRB(
          16,
          8,
          16,
          24,
        ),

        itemCount:
            _listings.length + (_hasMore ? 1 : 0),

        separatorBuilder: (context, index) {
          return const SizedBox(height: 16);
        },

        itemBuilder: (context, index) {

          if (index == _listings.length) {
            return Center(
              child: _isLoadingMore
                  ? const Padding(
                      padding: EdgeInsets.all(16),

                      child:
                          CircularProgressIndicator(),
                    )
                  : OutlinedButton(
                      onPressed: _loadMore,

                      child: const Text(
                        'Load More Crops',
                      ),
                    ),
            );
          }

          final listing = _listings[index];

          return MarketplaceCropCard(
            key: ValueKey(listing.listingId),

            listing: listing,

            service: widget.service,

            onTap: () => _openDetails(listing),
          );
        },
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,

      child: Column(
        children: [

          Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              16,
              16,
              8,
            ),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                _buildHeader(),

                const SizedBox(height: 18),

                _buildSearch(),

                const SizedBox(height: 12),

                _buildLocationAndSort(),

                const SizedBox(height: 10),

                _buildCategories(),

                const SizedBox(height: 10),

                if (!_isLoading && _error == null)
                  Text(
                    '$_totalListings crops available',

                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),

              ],
            ),
          ),

          Expanded(
            child: _buildResults(),
          ),

        ],
      ),
    );
  }
}