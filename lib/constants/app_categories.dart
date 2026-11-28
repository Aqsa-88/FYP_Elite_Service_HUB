/// Shared categories and boost packages used consistently across Customer, Provider, and Admin flows.
class AppCategories {
  static const List<String> serviceCategories = [
    'Real Estate',
    'Car Rental',
    'House Rental',
    'Photography',
    'Cafe & Restaurants',
    'Flight Booking',
    'Visa Services',
    'Tour Packages',
  ];

  static const List<String> listingFilters = [
    'All',
    'Saved',
    ...serviceCategories,
  ];

  static const List<Map<String, dynamic>> boostOptions = [
    {'label': 'Boost Ad For 7 Days', 'value': '7', 'days': 7, 'price': 500},
    {'label': 'Boost Ad For 15 Days', 'value': '15', 'days': 15, 'price': 1000},
    {'label': 'Boost Ad For 30 Days', 'value': '30', 'days': 30, 'price': 2500},
  ];

  static String normalize(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower.contains('photo')) return 'Photography';
    if (lower.contains('cafe') || lower.contains('restaurant')) {
      return 'Cafe & Restaurants';
    }
    for (final cat in serviceCategories) {
      if (cat.toLowerCase() == lower) return cat;
    }
    return raw.trim();
  }

  static bool matches(String serviceCategory, String selectedFilter) {
    final filter = selectedFilter.trim().toLowerCase();
    if (filter == 'all') return true;
    final svc = normalize(serviceCategory).toLowerCase();
    return svc == filter ||
        svc.contains(filter) ||
        filter.contains(svc) ||
        (filter.contains('photo') && svc.contains('photo'));
  }
}
