import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        //title: const Text('', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        // elevation: 0,
        //iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            // --- 🔳 Grid Section with Images ---
            StaggeredGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                _buildImageTile('assets/images/car.jpeg', 300),
                // 👈 height = 300
                _buildImageTile('assets/images/home.png', 200),
                // 👈 height = 200
                _buildImageTile('assets/images/house.jpeg', 300),
                _buildImageTile('assets/images/Photographer.jpeg', 200),
              ],
            ),
            const SizedBox(height: 10),

            Container(
              width: 600,
              height: 150,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                // 🔄 Yeh corner ko gol karega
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

            const SizedBox(height: 40), // --- Welcome Message ---

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.0),
              child: Text(
                'WelCome to Elite Services Hub',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),

            const SizedBox(height: 50),

            // --- Let's Start Button ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Container(
                width: double.infinity,
                height: 60,
                decoration: BoxDecoration(
                  color: Color(0xFF2f8283),
                  borderRadius: BorderRadius.circular(15.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 7,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: MaterialButton(
                  onPressed: () {
                    Navigator.pushNamed(context, '/login');
                    print('Navigating to Login Page!');
                  },
                  child: const Text(
                    'Let\'s Start',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      fontFamily: 'Arizonia',
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            Container(width: 150, height: 5, color: Colors.black),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _buildImageTile(String imagePath, double height) {
    return StaggeredGridTile.extent(
      crossAxisCellCount: 1, // 1 column width
      mainAxisExtent: height, // Exact height in pixels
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

  // 🧱 Grid Tile Builder Function
  // Widget _buildImageTile(String imagePath, int heightCells) {
  //   return StaggeredGridTile.count(
  //     crossAxisCellCount: 1,
  //     mainAxisCellCount: heightCells.toDouble(),
  //     child: ClipRRect(
  //       borderRadius: BorderRadius.circular(15),
  //       child: Image.asset(
  //         imagePath,
  //         fit: BoxFit.cover,
  //         errorBuilder: (context, error, stackTrace) => Container(
  //           color: Colors.grey[300],
  //           child: const Center(
  //             child: Icon(Icons.error_outline, color: Colors.red),
  //           ),
  //         ),
  //       ),
  //     ),
  //   );
  // }
}
