import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/service_model.dart';
import '../../constants/app_categories.dart';
import '../../theme/app_theme.dart';
import '../../utils/image_utils.dart';
import '../../utils/validators.dart';
import '../../services/cart_service.dart';
import '../../services/category_service.dart';
import '../../services/firestore_service.dart';
import '../../services/infra_readiness_service.dart';
import '../../utils/app_strings.dart';
import '../../widgets/app_motion.dart';
import 'user_custom_nav_bar.dart';

class ServicesListingScreen extends StatefulWidget {
  final String? initialCategory;
  final bool guestMode;
  const ServicesListingScreen({
    super.key,
    this.initialCategory,
    this.guestMode = false,
  });

  @override
  State<ServicesListingScreen> createState() => _ServicesListingScreenState();
}

class _ServicesListingScreenState extends State<ServicesListingScreen> {
  String _selectedCategory = 'All';
  String _sortBy = 'Default'; // Default | PriceLow | PriceHigh | Rating
  String _selectedLocation = 'All';
  String _referenceCity = 'Lahore';
  double? _maxDistanceKm;
  double _maxPrice = 50000;
  double _minRating = 0.0;
  int _serviceLimit = 50;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showSearch = false;
  final FirestoreService _firestoreService = FirestoreService();
  final CategoryService _categoryService = CategoryService();
  late final Stream<List<String>> _favoritesStream = widget.guestMode
      ? Stream<List<String>>.value(const [])
      : _firestoreService.getFavoritesStream();
  late final Stream<List<String>> _activeCategoriesStream =
      _categoryService.streamActiveCategories();
  late Stream<List<ServiceModel>> _allServicesStream =
      _firestoreService.getAllServices(limit: _serviceLimit);
  String _cachedSearchQuery = '';
  Stream<List<ServiceModel>> _searchStream =
      Stream<List<ServiceModel>>.value(const []);

  void _loadMoreServices() {
    setState(() {
      _serviceLimit += 20;
      _allServicesStream = _firestoreService.getAllServices(limit: _serviceLimit);
    });
  }

  Stream<List<ServiceModel>> _getSearchStream() {
    final trimmed = _searchQuery.trim();
    if (trimmed.length < 3) {
      if (_cachedSearchQuery.isNotEmpty) {
        _cachedSearchQuery = '';
        _searchStream = Stream<List<ServiceModel>>.value(const []);
      }
      return _searchStream;
    }
    if (trimmed != _cachedSearchQuery) {
      _cachedSearchQuery = trimmed;
      _searchStream = _firestoreService.searchServicesByKeyword(trimmed);
    }
    return _searchStream;
  }

  double _extractPrice(String price) => AppValidators.extractNumericPrice(price);

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null && widget.initialCategory!.isNotEmpty) {
      _selectedCategory = widget.initialCategory!.trim();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fgColor = AppTheme.textColor(context);
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceColor(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: fgColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          context.tx('Services Listing'),
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: fgColor,
            fontSize: 20,
          ),
        ),
        actions: [
          if (widget.guestMode)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: OutlinedButton(
                onPressed: () => Navigator.pushNamed(context, '/login'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.primary.withValues(alpha: 0.45)),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: Text(
                  context.tx('Sign In'),
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 11.5),
                ),
              ),
            ),
          AnimatedBuilder(
            animation: CartService.instance,
            builder: (context, _) {
              final count = CartService.instance.count;
              return IconButton(
                tooltip: AppStrings.tr('cart'),
                icon: Badge.count(
                  count: count,
                  isLabelVisible: count > 0,
                  child: Icon(Icons.shopping_cart_outlined, color: fgColor),
                ),
                onPressed: () => Navigator.pushNamed(
                  context,
                  widget.guestMode ? '/login' : '/cart',
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Filter Options',
            icon: Stack(
              children: [
                Icon(Icons.tune_rounded, color: fgColor),
                if (_maxPrice < 50000 || _minRating > 0 || _sortBy != 'Default' || _maxDistanceKm != null)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: _showFilterBottomSheet,
          ),
          IconButton(
            icon: Icon(_showSearch ? Icons.close : Icons.search, color: fgColor),
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              if (_showSearch)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search by title, category, or location...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      filled: true,
                      fillColor: AppTheme.canvasColor(context),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              _buildCategoryFilter(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.tx('Sort by:'),
                      style: GoogleFonts.poppins(fontSize: 12.5, color: AppTheme.mutedTextColor(context), fontWeight: FontWeight.w500),
                    ),
                    DropdownButton<String>(
                      value: _sortBy,
                      underline: const SizedBox.shrink(),
                      style: GoogleFonts.poppins(fontSize: 12.5, color: AppTheme.accentColor(context), fontWeight: FontWeight.w600),
                      items: [
                        DropdownMenuItem(value: 'Default', child: Text(context.tx('Default'))),
                        DropdownMenuItem(value: 'PriceLow', child: Text(context.tx('Price: Low to High'))),
                        DropdownMenuItem(value: 'PriceHigh', child: Text(context.tx('Price: High to Low'))),
                        DropdownMenuItem(value: 'Rating', child: Text(context.tx('Top Rated'))),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _sortBy = val);
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<String>>(
                  stream: _favoritesStream,
                  builder: (context, favSnap) {
                    final favoriteIds = favSnap.data ?? [];
                    return StreamBuilder<List<ServiceModel>>(
                      stream: _allServicesStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                            child: Text(
                              "Unable to load services: ${snapshot.error}",
                              style: GoogleFonts.poppins(color: Colors.red),
                              textAlign: TextAlign.center,
                            ),
                          );
                        }
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const AppSkeletonList(count: 5, cardHeight: 112);
                        }
                        final catalogServices = snapshot.data ?? [];
                        return StreamBuilder<List<ServiceModel>>(
                          stream: _getSearchStream(),
                          builder: (context, searchSnap) {
                            final byId = <String, ServiceModel>{
                              for (final s in catalogServices) s.id: s,
                              for (final s in (searchSnap.data ?? const <ServiceModel>[])) s.id: s,
                            };
                            final services = byId.values.toList();
                            final locations = <String>{
                              'All',
                              ...services
                                  .map((s) => s.location.trim())
                                  .where((loc) => loc.isNotEmpty),
                            }.toList();
                            final activeLoc = locations.contains(_selectedLocation) ? _selectedLocation : 'All';

                            // Category + Saved + Location + Search Filtering Logic
                            final selectedLabel = _selectedCategory;
                            final filteredServices = services.where((service) {
                              bool matchesCategory = true;
                              if (selectedLabel == 'Saved') {
                                matchesCategory = favoriteIds.contains(service.id);
                              } else if (selectedLabel != 'All') {
                                matchesCategory = AppCategories.matches(service.categoryId, selectedLabel);
                              }
                              final matchesLoc = activeLoc == 'All' ||
                                  service.location.trim().toLowerCase() == activeLoc.toLowerCase();
                              final matchesSearch = InfraReadinessService.matchesAllSearchTokens(
                                service,
                                _searchQuery,
                              );
                          final matchesPrice = _maxPrice >= 50000 || _extractPrice(service.price) <= _maxPrice;
                          final matchesRating = _minRating <= 0.0 || service.rating >= _minRating;
                          bool matchesDist = true;
                          if (_maxDistanceKm != null) {
                            final km = InfraReadinessService.serviceDistanceKm(
                              service: service,
                              referenceCity: _referenceCity,
                            );
                            matchesDist = km != null && km <= _maxDistanceKm!;
                          }
                          return matchesCategory && matchesLoc && matchesSearch && matchesPrice && matchesRating && matchesDist;
                        }).toList();

                        if (_sortBy == 'PriceLow') {
                          filteredServices.sort((a, b) => _extractPrice(a.price).compareTo(_extractPrice(b.price)));
                        } else if (_sortBy == 'PriceHigh') {
                          filteredServices.sort((a, b) => _extractPrice(b.price).compareTo(_extractPrice(a.price)));
                        } else if (_sortBy == 'Rating') {
                          filteredServices.sort((a, b) => b.rating.compareTo(a.rating));
                        } else {
                          filteredServices.sort((a, b) => (b.hasActiveBoost ? 1 : 0).compareTo(a.hasActiveBoost ? 1 : 0));
                        }

                        if (filteredServices.isEmpty) {
                          return Column(
                            children: [
                              _buildLocationFilterBar(locations, activeLoc),
                              Expanded(
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.search_off, size: 64, color: Colors.grey[300]),
                                      const SizedBox(height: 16),
                                      Text(
                                        "No services in '$selectedLabel'",
                                        style: GoogleFonts.poppins(color: Colors.grey),
                                      ),
                                      if (catalogServices.length >= _serviceLimit) ...[
                                        const SizedBox(height: 12),
                                        TextButton.icon(
                                          style: TextButton.styleFrom(
                                            foregroundColor: const Color(0xFF00675B),
                                          ),
                                          icon: const Icon(Icons.expand_more_rounded),
                                          label: Text(
                                            context.tx('Load More Services'),
                                            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                                          ),
                                          onPressed: _loadMoreServices,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        }

                        final hasMorePages = catalogServices.length >= _serviceLimit;
                        return Column(
                          children: [
                            _buildLocationFilterBar(locations, activeLoc),
                            Expanded(
                              child: ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: filteredServices.length + (hasMorePages ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (index == filteredServices.length) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      child: Center(
                                        child: TextButton.icon(
                                          style: TextButton.styleFrom(
                                            foregroundColor: const Color(0xFF00675B),
                                          ),
                                  icon: const Icon(Icons.expand_more_rounded),
                                  label: Text(context.tx('Load More Services'), style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                                  onPressed: _loadMoreServices,
                                ),
                              ),
                            );
                          }
                          final svc = filteredServices[index];
                          return AppFadeSlideIn(
                            index: index,
                            child: AppScaleTap(
                              child: _buildServiceCard(svc, favoriteIds.contains(svc.id)),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.guestMode
          ? null
          : CustomNavBar(
              selectedIndex: 0,
              onItemTapped: (_) {},
            ),
    );
  }

  void _showFilterBottomSheet() {
    double tempMaxPrice = _maxPrice;
    double tempMinRating = _minRating;
    String tempSortBy = _sortBy;
    String tempRefCity = _referenceCity;
    double? tempMaxDist = _maxDistanceKm;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Filter Services', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
                    TextButton(
                      onPressed: () {
                        setSheetState(() {
                          tempMaxPrice = 50000;
                          tempMinRating = 0.0;
                          tempSortBy = 'Default';
                          tempMaxDist = null;
                        });
                      },
                      child: Text('Reset', style: GoogleFonts.poppins(color: Colors.red, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Max Price:', style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    Text(
                      tempMaxPrice >= 50000 ? 'Any Price' : 'Up to PKR ${tempMaxPrice.toInt()}',
                      style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF00675B)),
                    ),
                  ],
                ),
                Slider(
                  value: tempMaxPrice,
                  min: 500,
                  max: 50000,
                  divisions: 99,
                  activeColor: const Color(0xFF00675B),
                  onChanged: (val) => setSheetState(() => tempMaxPrice = val),
                ),
                const SizedBox(height: 12),
                Text('Minimum Rating:', style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [0.0, 3.5, 4.0, 4.5].map((r) {
                    final isSel = tempMinRating == r;
                    final label = r == 0.0 ? 'All' : '$r+ ★';
                    return ChoiceChip(
                      label: Text(label, style: GoogleFonts.poppins(fontSize: 12, color: isSel ? Colors.white : AppTheme.textColor(context))),
                      selected: isSel,
                      selectedColor: const Color(0xFF00675B),
                      backgroundColor: AppTheme.chipBgColor(context),
                      onSelected: (val) {
                        if (val) setSheetState(() => tempMinRating = r);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text('Sort By:', style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ('Default', 'Featured'),
                    ('PriceLow', 'Price: Low to High'),
                    ('PriceHigh', 'Price: High to Low'),
                    ('Rating', 'Highest Rated'),
                  ].map((s) {
                    final isSel = tempSortBy == s.$1;
                    return ChoiceChip(
                      label: Text(s.$2, style: GoogleFonts.poppins(fontSize: 11.5, color: isSel ? Colors.white : AppTheme.textColor(context))),
                      selected: isSel,
                      selectedColor: const Color(0xFF00675B),
                      backgroundColor: AppTheme.chipBgColor(context),
                      onSelected: (val) {
                        if (val) setSheetState(() => tempSortBy = s.$1);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Near City Hub (${AppStrings.tr('near_me')}):',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: InfraReadinessService.supportedCityNames.contains(tempRefCity)
                          ? tempRefCity
                          : 'Lahore',
                      underline: const SizedBox.shrink(),
                      items: InfraReadinessService.supportedCityNames
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => tempRefCity = v);
                      },
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: <(double?, String)>[
                    (null, 'Any Distance'),
                    (10.0, 'Within 10 km'),
                    (25.0, 'Within 25 km'),
                    (50.0, 'Within 50 km'),
                  ].map((d) {
                    final isSel = tempMaxDist == d.$1;
                    return ChoiceChip(
                      label: Text(d.$2, style: GoogleFonts.poppins(fontSize: 11.5, color: isSel ? Colors.white : AppTheme.textColor(context))),
                      selected: isSel,
                      selectedColor: const Color(0xFF00675B),
                      backgroundColor: AppTheme.chipBgColor(context),
                      onSelected: (val) {
                        if (val) setSheetState(() => tempMaxDist = d.$1);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00675B),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      setState(() {
                        _maxPrice = tempMaxPrice;
                        _minRating = tempMinRating;
                        _sortBy = tempSortBy;
                        _referenceCity = tempRefCity;
                        _maxDistanceKm = tempMaxDist;
                      });
                      Navigator.pop(ctx);
                    },
                    child: Text('Apply Filters', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLocationFilterBar(List<String> locations, String activeLoc) {
    if (locations.length <= 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'City / Location:',
            style: GoogleFonts.poppins(fontSize: 12.5, color: AppTheme.mutedTextColor(context), fontWeight: FontWeight.w500),
          ),
          DropdownButton<String>(
            value: activeLoc,
            underline: const SizedBox.shrink(),
            style: GoogleFonts.poppins(fontSize: 12.5, color: AppTheme.accentColor(context), fontWeight: FontWeight.w600),
            items: locations
                .map((loc) => DropdownMenuItem(value: loc, child: Text(loc == 'All' ? 'All Locations' : loc)))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedLocation = val);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return StreamBuilder<List<String>>(
      stream: _activeCategoriesStream,
      builder: (context, snapshot) {
        final activeNames = snapshot.data ?? AppCategories.serviceCategories;
        final categories = ['All', 'Saved', ...activeNames];
        return Container(
          height: 50,
          margin: const EdgeInsets.only(top: 8),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final label = categories[index];
              final isSelected = label == _selectedCategory ||
                  (label != 'All' &&
                      label != 'Saved' &&
                      AppCategories.matches(label, _selectedCategory) &&
                      _selectedCategory != 'All' &&
                      _selectedCategory != 'Saved');
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = label),
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF00675B) : AppTheme.mintSurfaceColor(context),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: isSelected ? Colors.transparent : AppTheme.accentColor(context).withValues(alpha: 0.2),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? Colors.white : AppTheme.accentColor(context),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }


  Widget _buildServiceCard(ServiceModel service, bool isSaved) {
    final textMain = AppTheme.textColor(context);
    final textSub = AppTheme.mutedTextColor(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Section
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _buildServiceImage(service, 100, 100),
            ),
            const SizedBox(width: 16),
            
            // Details Section
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title + Featured Badge
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          service.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                            color: textMain,
                          ),
                        ),
                      ),
                      if (service.hasActiveBoost)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Featured',
                            style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.amber.shade900),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  
                  // Rating + Location + Distance
                  Row(
                    children: [
                      const Icon(Icons.star, size: 13, color: Colors.amber),
                      const SizedBox(width: 3),
                      Text(
                        service.rating <= 0 ? context.tx('New') : service.rating.toStringAsFixed(1),
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: textMain,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.location_on, size: 12, color: textSub),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          () {
                            final km = InfraReadinessService.serviceDistanceKm(
                              service: service,
                              referenceCity: _referenceCity,
                            );
                            if (km == null) return service.location;
                            return '${service.location} • ~${km.toStringAsFixed(0)} km';
                          }(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(fontSize: 11.5, color: textSub),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Consistent Bottom Row: Price on left, Bookmark + View Details pill on right
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppValidators.formatPkr(service.price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                            color: const Color(0xFF00675B),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 32,
                        height: 32,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(
                            isSaved ? Icons.bookmark : Icons.bookmark_border,
                            size: 20,
                            color: isSaved ? AppTheme.accentColor(context) : textSub,
                          ),
                          onPressed: () async {
                            if (widget.guestMode) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Sign in to save favorite services.')),
                              );
                              Navigator.pushNamed(context, '/login');
                              return;
                            }
                            final savedNow = await _firestoreService.toggleFavorite(service.id);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  duration: const Duration(seconds: 1),
                                  content: Text(savedNow ? 'Saved to Favorites' : 'Removed from Favorites'),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () {
                          Navigator.pushNamed(context, '/DetailScreen', arguments: service);
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          height: 30,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF00675B),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            context.tx('View Details'),
                            maxLines: 1,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceImage(ServiceModel service, double width, double height) {
    final source = (service.imageBase64 != null && service.imageBase64!.isNotEmpty)
        ? service.imageBase64
        : service.imageUrl;
    return ImageUtils.buildImage(
      source,
      width: width,
      height: height,
      fallback: _buildPlaceholder(width, height),
    );
  }

  Widget _buildPlaceholder(double width, double height) {
    return Container(
      width: width,
      height: height,
      color: Colors.grey.shade200,
      child: const Icon(Icons.image_not_supported, color: Colors.grey),
    );
  }
}
