class MarketplaceFilterModel {

  final String search;
  final String category;
  final String state;
  final String district;
  final String sort;

  const MarketplaceFilterModel({

    this.search = '',
    this.category = '',
    this.state = '',
    this.district = '',
    this.sort = 'latest',
  });

  static const Map<String, String> categories = {
    '': 'All',
    'cereals': 'Cereals',
    'pulses': 'Pulses',
    'vegetables': 'Vegetables',
    'fruits': 'Fruits',
    'oilseeds': 'Oilseeds',
    'spices': 'Spices',
    'millets': 'Millets',
    'other': 'Others',
  };

  static const Map<String, String> sortOptions = {
    'latest': 'Latest listings',
    'price_low': 'Price: Low to high',
    'price_high': 'Price: High to low',
    'harvest_soon': 'Earliest harvest',
    'deadline_soon': 'Purchase deadline',
  };

  MarketplaceFilterModel copyWith({
    String? search,
    String? category,
    String? state,
    String? district,
    String? sort,
  }) {
    return MarketplaceFilterModel(
      search: search ?? this.search,
      category: category ?? this.category,
      state: state ?? this.state,
      district: district ?? this.district,
      sort: sort ?? this.sort,
    );
  }

  Map<String, String> toQueryParameters({
    int page = 1,
    int perPage = 10,
  }) {
    return {
      if (search.trim().isNotEmpty)
        'search': search.trim(),

      if (category.isNotEmpty)
        'category': category,

      if (state.isNotEmpty)
        'state': state,

      if (district.isNotEmpty)
        'district': district,

      'sort': sort,

      'page': page.toString(),

      'per_page': perPage.toString(),
    };
  }

  int get activeFilterCount {
    int count = 0;

    if (category.isNotEmpty) count++;

    if (state.isNotEmpty) count++;

    if (district.isNotEmpty) count++;

    if (sort != 'latest') count++;

    return count;
  }
}