import 'package:flutter/material.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/app_strings.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/widgets/app_motion.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const CompactLanguageChip(),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: isDark ? 'Switch to Light Theme' : 'Switch to Dark Theme',
                        icon: Icon(
                          isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                          color: AppTheme.textColor(context),
                        ),
                        onPressed: () => ThemeController.toggleTheme(),
                      ),
                    ],
                  ),
                  StaggeredGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    children: [
                      _buildImageTile('assets/images/car.jpeg', 190),
                      _buildImageTile('assets/images/home.png', 130),
                      _buildImageTile('assets/images/house.jpeg', 190),
                      _buildImageTile('assets/images/Photographer.jpeg', 130),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 130,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.asset(
                        'assets/images/aroplan.jpeg',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey[300],
                          child: const Center(child: Icon(Icons.error_outline)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  AppFadeSlideIn(
                    index: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      child: Text(
                        context.tx('Welcome to Elite Services Hub'),
                        textAlign: TextAlign.center,
                        style: AppTheme.headingStyle(size: 22),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppFadeSlideIn(
                    index: 2,
                    child: Text(
                      context.tx('Book trusted professionals or offer your services effortlessly.'),
                      textAlign: TextAlign.center,
                      style: AppTheme.bodyStyle(size: 13.5, color: AppTheme.mutedTextColor(context)),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Column(
                        children: [
                          AnimatedButton(
                            onPressed: () {
                              Navigator.pushNamed(context, '/login');
                            },
                            text: "Let's Start",
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: () => Navigator.pushNamed(context, '/browse'),
                              icon: const Icon(Icons.explore_outlined, size: 18),
                              label: Text(
                                context.tx('Browse Services First'),
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageTile(String imagePath, double height) {
    return StaggeredGridTile.extent(
      crossAxisCellCount: 1,
      mainAxisExtent: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Image.asset(
          imagePath,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: Colors.grey[300],
            child: const Center(
              child: Icon(Icons.error_outline, color: Colors.red),
            ),
          ),
        ),
      ),
    );
  }
}
