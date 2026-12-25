import 'package:flutter/material.dart';

import '../../models/marketplace_filter_model.dart';
import '../../models/marketplace_location_model.dart';


class MarketplaceFilterSheet extends StatefulWidget {
  final MarketplaceFilterModel initialFilters;

  final List<MarketplaceLocationModel> locations;

  const MarketplaceFilterSheet({
    super.key,
    required this.initialFilters,
    required this.locations,
  });

  @override
  State<MarketplaceFilterSheet> createState() =>
      _MarketplaceFilterSheetState();
}


class _MarketplaceFilterSheetState
    extends State<MarketplaceFilterSheet> {

  late MarketplaceFilterModel _filters;

  static const Color primaryColor =
      Color(0xFF214D35);

  @override
  void initState() {
    super.initState();

    _filters = widget.initialFilters;

    final validState = widget.locations.any(
      (location) =>
          location.state == _filters.state,
    );

    if (!validState) {
      _filters = _filters.copyWith(
        state: '',
        district: '',
      );
    }

    if (!_districts.contains(_filters.district)) {
      _filters = _filters.copyWith(
        district: '',
      );
    }
  }


  List<String> get _districts {
    for (final location in widget.locations) {
      if (location.state == _filters.state) {
        return location.districts
            .map((item) => item.district)
            .toList();
      }
    }

    return [];
  }


  Widget _dropdown({
    required String label,
    required String value,
    required Map<String, String> options,
    required ValueChanged<String?>? onChanged,
  }) {
    return DropdownButtonFormField<String>(
      key: ValueKey('$label-$value'),

      initialValue: value,

      isExpanded: true,

      decoration: InputDecoration(
        labelText: label,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      items: options.entries.map((entry) {
        return DropdownMenuItem<String>(
          value: entry.key,

          child: Text(
            entry.value,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),

      onChanged: onChanged,
    );
  }


  void _resetFilters() {
    setState(() {
      _filters = MarketplaceFilterModel(
        search: _filters.search,
      );
    });
  }


  @override
  Widget build(BuildContext context) {
    final states = <String, String>{
      '': 'All states',

      for (final location in widget.locations)
        location.state: location.state,
    };

    final districts = <String, String>{
      '': 'All districts',

      for (final district in _districts)
        district: district,
    };

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            Row(
              children: [

                const Expanded(
                  child: Text(
                    'Filter Crops',

                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ),

                TextButton(
                  onPressed: _resetFilters,
                  child: const Text('Reset'),
                ),

              ],
            ),

            const SizedBox(height: 20),

            _dropdown(
              label: 'State',

              value: _filters.state,

              options: states,

              onChanged: (value) {
                setState(() {
                  _filters = _filters.copyWith(
                    state: value ?? '',
                    district: '',
                  );
                });
              },
            ),

            const SizedBox(height: 16),

            _dropdown(
              label: 'District',

              value: _filters.district,

              options: districts,

              onChanged: _filters.state.isEmpty
                  ? null
                  : (value) {
                      setState(() {
                        _filters = _filters.copyWith(
                          district: value ?? '',
                        );
                      });
                    },
            ),

            const SizedBox(height: 24),

            const Text(
              'Crop Category',

              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,

              children: MarketplaceFilterModel
                  .categories.entries
                  .map((entry) {

                final selected =
                    _filters.category == entry.key;

                return ChoiceChip(
                  label: Text(entry.value),

                  selected: selected,

                  selectedColor:
                      const Color(0xFFDCEAD5),

                  onSelected: (_) {
                    setState(() {
                      _filters = _filters.copyWith(
                        category: entry.key,
                      );
                    });
                  },
                );

              }).toList(),
            ),

            const SizedBox(height: 24),

            _dropdown(
              label: 'Sort by',

              value: _filters.sort,

              options:
                  MarketplaceFilterModel.sortOptions,

              onChanged: (value) {
                setState(() {
                  _filters = _filters.copyWith(
                    sort: value ?? 'latest',
                  );
                });
              },
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                    _filters,
                  );
                },

                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,

                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                  ),
                ),

                child: const Text('Apply Filters'),
              ),
            ),

          ],
        ),
      ),
    );
  }
}