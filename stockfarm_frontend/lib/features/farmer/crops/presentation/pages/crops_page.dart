import 'package:flutter/material.dart';

import '../../models/crop_model.dart';
import '../../services/crop_service.dart';

import '../widgets/crop_card.dart';
import '../widgets/crop_form_helpers.dart';

import 'crop_registration_page.dart';
import 'crop_details_page.dart';

class CropsPage extends StatefulWidget {
  final CropService service;

  const CropsPage({
    super.key,
    required this.service,
  });

  @override
  State<CropsPage> createState() => CropsPageState();
}

class CropsPageState extends State<CropsPage> {
  final TextEditingController _searchController =
      TextEditingController();

  List<CropModel> _crops = [];

  bool _isLoading = true;

  String? _error;

  String _selectedFilter = 'all';

  String _searchQuery = '';

  static const _filters = {
    'all': 'All',
    'approved': 'Approved',
    'pending': 'Pending',
    'draft': 'Draft',
    'rejected': 'Rejected',
    'inactive': 'Inactive',
  };

  @override
  void initState() {
    super.initState();

    refresh();
  }

  @override
  void dispose() {
    _searchController.dispose();

    super.dispose();
  }

  Future<void> refresh() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final crops = await widget.service.getCrops();

      if (!mounted) return;

      setState(() {
        _crops = crops;
      });

    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
      });

    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ---------------------------
  // Crop statistics
  // ---------------------------

  int get _totalCrops =>
      _crops.where((crop) => crop.isActive).length;

  int get _approvedCrops =>
      _crops.where((crop) =>
          crop.isActive &&
          crop.verificationStatus == 'approved').length;

  int get _pendingCrops =>
      _crops.where((crop) =>
          crop.isActive &&
          crop.verificationStatus == 'pending').length;

  int get _draftCrops =>
      _crops.where((crop) =>
          crop.isActive &&
          crop.verificationStatus == 'draft').length;

  // ---------------------------
  // Search and filtering
  // ---------------------------

  List<CropModel> get _filteredCrops {
    final query = _searchQuery.trim().toLowerCase();

    return _crops.where((crop) {

      bool matchesFilter;

      if (_selectedFilter == 'inactive') {
        matchesFilter = !crop.isActive;

      } else if (_selectedFilter == 'all') {
        matchesFilter = crop.isActive;

      } else {
        matchesFilter =
            crop.isActive &&
            crop.verificationStatus == _selectedFilter;
      }

      final searchableText = [
        crop.cropName,
        crop.cropVariety ?? '',
        crop.farmName,
        crop.cropCategory,
      ].join(' ').toLowerCase();

      final matchesSearch =
          query.isEmpty ||
          searchableText.contains(query);

      return matchesFilter && matchesSearch;

    }).toList();
  }

  // ---------------------------
  // Navigation
  // ---------------------------

  Future<void> _registerCrop() async {

    await Navigator.push<bool>(
      context,

      MaterialPageRoute(
        builder: (_) => CropRegistrationPage(
          service: widget.service,
        ),
      ),
    );

    if (!mounted) return;

    // Refresh even if the farmer exits halfway.
    // A draft might already have been created.

    await refresh();
  }

  Future<void> _openCrop(CropModel crop) async {

    await Navigator.push<bool>(
      context,

      MaterialPageRoute(
        builder: (_) => CropDetailsPage(
          cropId: crop.id,
          service: widget.service,
        ),
      ),
    );

    if (!mounted) return;

    await refresh();
  }

  // ---------------------------
  // Statistics card
  // ---------------------------

  Widget _statCard({
    required String label,
    required int value,
    required IconData icon,
    required Color color,
    required String filter,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),

      onTap: () {
        setState(() {
          _selectedFilter = filter;
        });
      },

      child: Container(
        padding: const EdgeInsets.all(14),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(14),

          border: Border.all(
            color: _selectedFilter == filter
                ? cropPrimaryColor
                : Colors.grey.shade200,
          ),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Container(
              padding: const EdgeInsets.all(9),

              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),

                borderRadius:
                    BorderRadius.circular(10),
              ),

              child: Icon(
                icon,
                color: color,
                size: 22,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              '$value',

              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: cropPrimaryColor,
              ),
            ),

            Text(
              label,

              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistics() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statCard(
                label: 'Total Crops',
                value: _totalCrops,
                icon: Icons.grass,
                color: cropPrimaryColor,
                filter: 'all',
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: _statCard(
                label: 'Approved',
                value: _approvedCrops,
                icon: Icons.verified_outlined,
                color: Colors.green,
                filter: 'approved',
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: _statCard(
                label: 'Pending',
                value: _pendingCrops,
                icon: Icons.schedule,
                color: Colors.orange,
                filter: 'pending',
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: _statCard(
                label: 'Drafts',
                value: _draftCrops,
                icon: Icons.description_outlined,
                color: Colors.blueGrey,
                filter: 'draft',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearch() {
    return TextField(
      controller: _searchController,

      onChanged: (value) {
        setState(() {
          _searchQuery = value;
        });
      },

      decoration: cropInputDecoration(
        'Search Crops',
        hint: 'Crop name, variety or farm',
        icon: Icons.search,
      ).copyWith(
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                onPressed: () {
                  _searchController.clear();

                  setState(() {
                    _searchQuery = '';
                  });
                },

                icon: const Icon(Icons.close),
              ),
      ),
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,

      child: Row(
        children: _filters.entries.map((entry) {

          final selected =
              _selectedFilter == entry.key;

          return Padding(
            padding: const EdgeInsets.only(right: 8),

            child: ChoiceChip(
              label: Text(entry.value),

              selected: selected,

              selectedColor: cropPrimaryColor,

              backgroundColor: Colors.white,

              showCheckmark: false,

              labelStyle: TextStyle(
                color: selected
                    ? Colors.white
                    : cropPrimaryColor,
              ),

              onSelected: (_) {
                setState(() {
                  _selectedFilter = entry.key;
                });
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    final noCrops = _crops.isEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 40,
        horizontal: 16,
      ),

      child: Column(
        children: [
          Icon(
            noCrops
                ? Icons.grass
                : Icons.search_off,

            size: 65,

            color: cropPrimaryColor.withValues(
              alpha: 0.6,
            ),
          ),

          const SizedBox(height: 16),

          Text(
            noCrops
                ? 'No crops registered yet'
                : 'No matching crops',

            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: cropPrimaryColor,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            noCrops
                ? 'Register your first crop and create '
                  'a harvest share listing.'
                : 'Try changing the search or filter.',

            textAlign: TextAlign.center,

            style: const TextStyle(
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 18),

          if (noCrops)
            FilledButton.icon(
              onPressed: _registerCrop,

              icon: const Icon(Icons.add),

              label: const Text('Register Crop'),

              style: FilledButton.styleFrom(
                backgroundColor: cropPrimaryColor,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const Icon(
              Icons.error_outline,
              size: 50,
              color: Colors.red,
            ),

            const SizedBox(height: 12),

            Text(
              _error ?? 'Unable to load crops',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: refresh,

              icon: const Icon(Icons.refresh),

              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: cropPrimaryColor,
        ),
      );
    }

    if (_error != null) {
      return _buildError();
    }

    final crops = _filteredCrops;

    return ColoredBox(
      color: cropBackgroundColor,

      child: RefreshIndicator(
        onRefresh: refresh,

        color: cropPrimaryColor,

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.all(16),

          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'My Crops',

                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: cropPrimaryColor,
                    ),
                  ),
                ),

                IconButton(
                  onPressed: refresh,

                  icon: const Icon(
                    Icons.refresh,
                    color: cropPrimaryColor,
                  ),
                ),
              ],
            ),

            const Text(
              'Manage your crops and harvest listings.',

              style: TextStyle(
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 20),

            _buildStatistics(),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,

              child: FilledButton.icon(
                onPressed: _registerCrop,

                icon: const Icon(Icons.add),

                label: const Text(
                  'Register New Crop',
                ),

                style: FilledButton.styleFrom(
                  backgroundColor: cropPrimaryColor,

                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            _buildSearch(),

            const SizedBox(height: 12),

            _buildFilters(),

            const SizedBox(height: 16),

            Text(
              '${crops.length} crops found',

              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: cropPrimaryColor,
              ),
            ),

            const SizedBox(height: 12),

            if (crops.isEmpty)
              _buildEmptyState()

            else
              ...crops.map(
                (crop) => Padding(
                  padding: const EdgeInsets.only(
                    bottom: 12,
                  ),

                  child: CropCard(
                    crop: crop,
                    onTap: () => _openCrop(crop),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}