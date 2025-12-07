// // lib/app_theme.dart
// import 'package:flutter/material.dart';
//
// class AppTheme {
//   static ThemeData get lightTheme {
//     return ThemeData(
//       primaryColor: const Color(0xFFADD8E6), // A light blue, similar to the accent in the image
//     //  hintColor: Colors.white,
//       fontFamily: 'Roboto', // Or any custom font if you have one
//       scaffoldBackgroundColor: Colors.grey[100], // Set default scaffold background here
//
//       inputDecorationTheme: InputDecorationTheme(
//         filled: true,
//        // fillColor: Colors.white,
//         contentPadding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 16.0),
//         border: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(10.0),
//           borderSide: BorderSide.none, // No border line initially
//         ),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(10.0),
//           borderSide: BorderSide.none, // No border line when enabled
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(10.0),
//           borderSide: const BorderSide(color: Color(0xFFADD8E6), width: 1.5), // Light blue border when focused
//         ),
//       ),
//       elevatedButtonTheme: ElevatedButtonThemeData(
//         style: ElevatedButton.styleFrom(
//           backgroundColor: const Color(0xFFFFFFFF), // Light blue background
//           foregroundColor: Colors.black, // White text
//           padding: const EdgeInsets.symmetric(vertical: 16.0),
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(10.0),
//           ),
//           textStyle: const TextStyle(
//             fontSize: 18,
//             fontWeight: FontWeight.bold,
//             letterSpacing: 1.0,
//           ),
//         ),
//       ),
//       textButtonTheme: TextButtonThemeData(
//         style: TextButton.styleFrom(
//         //  foregroundColor: Colors.black54, // Dark grey for text buttons
//           textStyle: const TextStyle(
//             fontSize: 14,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//       ),
//       // Add any other global theme properties here
//     );
//   }
// }