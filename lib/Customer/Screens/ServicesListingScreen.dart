import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/service_model.dart';
import '../../constants/app_categories.dart';
import '../../utils/image_utils.dart';
import '../../utils/validators.dart';
import '../../services/firestore_service.dart';
import 'user_custom_nav_bar.dart';

class ServicesListingScreen extends StatefulWidget {
  final String? initialCategory;
  const ServicesListingScreen({super.key, this.initialCategory});

  @override
  State<ServicesListingScreen> createState() => _ServicesListingScreenState();
}

class _ServicesListingScreenState extends State<ServicesListingScreen> {
  final List<String> _categories = AppCategories.listingFilters;
  int _selectedCategoryIndex = 0;
  String _sortBy = 'Default'; // Default | PriceLow | PriceHigh | Rating
  String _selectedLocation = 'All';
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showSearch = false;
  final FirestoreService _firestoreService = FirestoreService();

  double _extractPrice(String price) => AppValidators.extractNumericPrice(price);

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null && widget.initialCategory!.isNotEmpty) {
      final target = widget.initialCategory!.toLowerCase();
      final idx = _categories.indexWhere((c) {
        final lc = c.toLowerCase();
        return lc == target || lc.contains(target) || target.contains(lc) ||
            (target.contains('photo') && lc.contains('photo'));
      });
      if (idx != -1) _selectedCategoryIndex = idx;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Services Listing',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: Colors.black,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(_showSearch ? Icons.close : Icons.search, color: Colors.black),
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
                      fillColor: Colors.grey.shade100,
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
                      'Sort by:',
                      style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                    ),
                    DropdownButton<String>(
                      value: _sortBy,
                      underline: const SizedBox.shrink(),
                      style: GoogleFonts.poppins(fontSize: 12.5, color: const Color(0xFF00675B), fontWeight: FontWeight.w600),
                      items: const [
                        DropdownMenuItem(value: 'Default', child: Text('Default')),
                        DropdownMenuItem(value: 'PriceLow', child: Text('Price: Low to High')),
                        DropdownMenuItem(value: 'PriceHigh', child: Text('Price: High to Low')),
                        DropdownMenuItem(value: 'Rating', child: Text('Top Rated')),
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
                  stream: _firestoreService.getFavoritesStream(),
                  builder: (context, favSnap) {
                    final favoriteIds = favSnap.data ?? [];
                    return StreamBuilder<List<ServiceModel>>(
                      stream: _firestoreService.getAllServices(),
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
                          return const Center(child: CircularProgressIndicator());
                        }
                        final services = snapshot.data ?? [];
                        final locations = <String>{
                          'All',
                          ...services
                              .map((s) => s.location.trim())
                              .where((loc) => loc.isNotEmpty),
                        }.toList();
                        final activeLoc = locations.contains(_selectedLocation) ? _selectedLocation : 'All';

                        // Category + Saved + Location + Search Filtering Logic
                        final selectedLabel = _categories[_selectedCategoryIndex];
                        final filteredServices = services.where((service) {
                          bool matchesCategory = true;
                          if (selectedLabel == 'Saved') {
                            matchesCategory = favoriteIds.contains(service.id);
                          } else if (_selectedCategoryIndex != 0) {
                            matchesCategory = AppCategories.matches(service.categoryId, selectedLabel);
                          }
                          final matchesLoc = activeLoc == 'All' ||
                              service.location.trim().toLowerCase() == activeLoc.toLowerCase();
                          final matchesSearch = _searchQuery.isEmpty ||
                              service.title.toLowerCase().contains(_searchQuery) ||
                              service.categoryId.toLowerCase().contains(_searchQuery) ||
                              service.location.toLowerCase().contains(_searchQuery);
                          return matchesCategory && matchesLoc && matchesSearch;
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
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        }

                        return Column(
                          children: [
                            _buildLocationFilterBar(locations, activeLoc),
                            Expanded(
                              child: ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: filteredServices.length,
                                itemBuilder: (context, index) {
                                  final svc = filteredServices[index];
                                  return _buildServiceCard(svc, favoriteIds.contains(svc.id));
                                },
                              ),
                            ),
                          ],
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
      bottomNavigationBar: CustomNavBar(
        selectedIndex: 0,
        onItemTapped: (_) {},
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
            style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
          ),
          DropdownButton<String>(
            value: activeLoc,
            underline: const SizedBox.shrink(),
            style: GoogleFonts.poppins(fontSize: 12.5, color: const Color(0xFF00675B), fontWeight: FontWeight.w600),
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
    return Container(
      height: 50,
      margin: const EdgeInsets.only(top: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          bool isSelected = _selectedCategoryIndex == index;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategoryIndex = index),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF00675B) : const Color(0xFFCAEEEF).withOpacity(0.5),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: isSelected ? Colors.transparent : const Color(0xFF00675B).withOpacity(0.1),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                _categories[index],
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : const Color(0xFF00675B),
                ),
              ),
            ),
          );
        },
      ),
    );
  }


  Widget _buildServiceCard(ServiceModel service, bool isSaved) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.grey.shade100),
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
                            color: Colors.black87,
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
                  
                  // Price
                  Text(
                    AppValidators.formatPkr(service.price),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                      color: const Color(0xFF00675B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  
                  // Location
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 12, color: Colors.black54),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          service.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),
                   const SizedBox(height: 4),

                   // Rating
                   Row(
                    children: [
                      const Icon(Icons.star, size: 12, color: Colors.amber),
                      const SizedBox(width: 4),
                      Text(
                        service.rating <= 0 ? 'New' : service.rating.toStringAsFixed(1),
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 8),

                  // Actions (Bookmark + View Details)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          isSaved ? Icons.bookmark : Icons.bookmark_border,
                          size: 22,
                          color: isSaved ? const Color(0xFF00675B) : Colors.black54,
                        ),
                        onPressed: () async {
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
                      const SizedBox(width: 6),
                      Flexible(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.pushNamed(context, '/DetailScreen', arguments: service);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00675B),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'View Details',
                                maxLines: 1,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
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
