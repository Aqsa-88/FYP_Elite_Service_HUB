// // lib/BottomNavBar.dart (or lib/widgets/main_nav_bar.dart, if you put it in widgets folder)
// import 'package:flutter/material.dart';
// import 'package:my_project_eliteserviceshub/Screen/Customer/CustomerDashboard.dart';
//
// import 'FeedbackScreen .dart';
// import 'MessageListScreen.dart';
// import 'NotificationScreen.dart';
// import 'ProfileScreen.dart';
//
// // Make sure your app's main.dart file uses this BottomNavBar as its home widget
// // Example in main.dart:
// // class MyApp extends StatelessWidget {
// //   @override
// //   Widget build(BuildContext context) {
// //     return MaterialApp(
// //       title: 'My Services App',
// //       theme: ThemeData(
// //         primarySwatch: Colors.blue,
// //       ),
// //       home: const BottomNavBar(), // This is your main navigation hub
// //     );
// //   }
// // }
//
// class BottomNaviBar extends StatefulWidget {
//   const BottomNaviBar({Key? key})
//     : super(key: key); // Use Key? key and super(key: key)
//
//   @override
//   State<BottomNaviBar> createState() => _BottomNavBarState();
// }
//
// class _BottomNavBarState extends State<BottomNaviBar> {
//   int _selectedIndex = 0; // Default to the first tab (Home)
//
//   // List of all screens corresponding to the navigation bar items
//   // Ensure the order matches the order of BottomNavigationBarItems
//   final List<Widget> _screens = [
//     const CustomerDashboard(),
//     // Index 0: Home screen (your former HomePage)
//     const MessageListScreen(),
//     // Index 1: Messages screen
//     const NotificationScreen(),
//     // Index 2: Notifications screen
//     // IMPORTANT: FeedbackScreen requires transactionTitle. This might not be suitable here.
//     // If FeedbackScreen doesn't need a dynamic title on initial load, provide an empty string.
//     // Otherwise, consider if this screen truly belongs directly in the main nav bar.
//     const FeedbackScreen(transactionTitle: ''),
//     // Index 3: Feedback screen (Heart icon's intended screen)
//     const ProfileScreen(),
//     // Index 4: Profile screen
//   ];
//
//   void _onItemTapped(int index) {
//     setState(() {
//       _selectedIndex = index;
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       // The currently selected screen will be displayed in the body
//       body: _screens[_selectedIndex],
//
//       // Your custom Bottom Navigation Bar content
//       bottomNavigationBar: Container(
//         decoration: const BoxDecoration(
//           color: const Color(0xFF2F8283),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.white,
//               blurRadius: 10,
//               offset: Offset(0, -2), // Shadow slightly above the container
//             ),
//           ],
//           borderRadius: BorderRadius.only(
//             topLeft: Radius.circular(20),
//             topRight: Radius.circular(20),
//           ),
//         ),
//         child: BottomNavigationBar(
//           backgroundColor: Colors.transparent,
//           // Important: makes the Container's color visible
//           elevation: 0,
//           // Removes default BottomNavigationBar shadow
//           type: BottomNavigationBarType.fixed,
//           // Essential for more than 3 items
//           currentIndex: _selectedIndex,
//           // Connects to the state variable
//           selectedItemColor: Colors.blueAccent,
//           // Color for the selected icon
//           unselectedItemColor: Colors.white,
//           // Color for unselected icons
//           onTap: _onItemTapped,
//           // Callback when an item is tapped
//           showSelectedLabels: false,
//           // Don't show text labels below icons
//           showUnselectedLabels: false,
//           // Don't show text labels below icons
//           items: <BottomNavigationBarItem>[
//             BottomNavigationBarItem(
//               icon: Image.asset(
//                 'assets/images/naHome.png', // Home icon asset
//                 height: 24,
//                 width: 24,
//                 color: _selectedIndex == 0
//                     ? Colors.blueAccent
//                     : Colors.white, // Apply color based on selection
//               ),
//               label: '', // Empty label as showSelectedLabels is false
//             ),
//             BottomNavigationBarItem(
//               icon: Image.asset(
//                 'assets/images/Mail.png', // Mail icon asset
//                 height: 24,
//                 width: 24,
//                 color: _selectedIndex == 1 ? Colors.blueAccent : Colors.white,
//               ),
//               label: '',
//             ),
//             BottomNavigationBarItem(
//               icon: Image.asset(
//                 'assets/images/Bell.png', // Notifications icon asset
//                 height: 24,
//                 width: 24,
//                 color: _selectedIndex == 2
//                     ? Colors.blueAccent
//                     : Colors.white, // Correct index for Bell
//               ),
//               label: '',
//             ),
//             BottomNavigationBarItem(
//               icon: Image.asset(
//                 'assets/images/Heart.png', // Favorite icon asset
//                 height: 24,
//                 width: 24,
//                 color: _selectedIndex == 3
//                     ? Colors.blueAccent
//                     : Colors.white, // Correct index for Heart
//               ),
//               label: '',
//             ),
//             BottomNavigationBarItem(
//               icon: CircleAvatar(
//                 radius: 12,
//                 backgroundImage: const AssetImage(
//                   'assets/images/Avatar.png',
//                 ), // Profile pic asset
//                 // No color property here, as it's an image.
//                 // If you want a border around the avatar for selection, you would wrap it in a Container.
//               ),
//               label: '',
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // Removed the duplicate commented-out class to avoid confusion.
//
// // import 'package:flutter/cupertino.dart';
// // import 'package:flutter/material.dart';
// //
// // class BottomNavBar extends StatefulWidget {
// //   const BottomNavBar({super.key});
// //
// //   @override
// //   State<BottomNavBar> createState() => _BottomNavBarState();
// // }
// //
// // class _BottomNavBarState extends State<BottomNavBar> {
// //   int _selectedIndex = 0;
// //
// //   void _onItemTapped(int index) {
// //     setState(() {
// //       _selectedIndex = index;
// //     });
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return Container(
// //       decoration: const BoxDecoration(
// //         color: Colors.white,
// //         boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
// //         borderRadius: BorderRadius.only(
// //           topLeft: Radius.circular(20),
// //           topRight: Radius.circular(20),
// //         ),
// //       ),
// //       child: BottomNavigationBar(
// //         backgroundColor: Colors.transparent,
// //         elevation: 0,
// //         type: BottomNavigationBarType.fixed,
// //         currentIndex: _selectedIndex,
// //         selectedItemColor: Colors.blueAccent,
// //         unselectedItemColor: Colors.grey,
// //         onTap: _onItemTapped,
// //         showSelectedLabels: false,
// //         showUnselectedLabels: false,
// //         items: <BottomNavigationBarItem>[
// //           BottomNavigationBarItem(
// //             icon: Image.asset(
// //               'assets/images/naHome.png', // Home icon asset
// //               height: 24, // Adjust size
// //               width: 24,
// //               color: _selectedIndex == 0
// //                   ? Colors.blueAccent
// //                   : Colors.grey, // Apply color based on selection
// //             ),
// //             label: '',
// //           ),
// //           BottomNavigationBarItem(
// //             icon: Image.asset(
// //               'assets/images/Mail.png', // Mail icon asset
// //               height: 24,
// //               width: 24,
// //               color: _selectedIndex == 1 ? Colors.blueAccent : Colors.grey,
// //             ),
// //             label: '',
// //           ),
// //           BottomNavigationBarItem(
// //             icon: Image.asset(
// //               'assets/images/Bell.png',
// //               // Notifications icon asset
// //               height: 24,
// //               width: 24,
// //               color: _selectedIndex == 2 ? Colors.blueAccent : Colors.grey,
// //             ),
// //             label: '',
// //           ),
// //           BottomNavigationBarItem(
// //             icon: Image.asset(
// //               'assets/images/Heart.png', // Favorite icon asset
// //               height: 24,
// //               width: 24,
// //               color: _selectedIndex == 3 ? Colors.blueAccent : Colors.grey,
// //             ),
// //             label: '',
// //           ),
// //           BottomNavigationBarItem(
// //             icon: CircleAvatar(
// //               radius: 12,
// //               backgroundImage: AssetImage(
// //                 'assets/images/Avatar.png',
// //               ), // Profile pic asset
// //             ),
// //             label: '',
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }
