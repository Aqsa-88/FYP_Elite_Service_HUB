import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

// ---- PROVIDER SCREENS ----
import 'Provider/Screens/provider_dashboard_screen.dart';
import 'Provider/Screens/add_services_screen.dart';
import 'Provider/Screens/transaction_history_screen.dart' as P;
import 'Provider/Screens/profile_screen.dart' as P;
import 'Provider/Screens/notification_screen.dart' as P;
import 'Provider/Screens/feedback_screen.dart' as P;
import 'Provider/Screens/My_Listing.dart';
import 'Provider/Screens/message_screen.dart' hide ChatScreen;
import 'Provider/Screens/my_active_service_screen.dart';
import 'Provider/Screens/booking_details_screen.dart';
import 'Provider/Screens/approve_services_screen.dart';
import 'Provider/Screens/activation_ads_screen.dart';
import 'Provider/Screens/payment_confirmation_screen.dart';
import 'Provider/Screens/activation_service_screen.dart';

// ---- CUSTOMER SCREENS ----
import 'Customer/Screens/ProfileScreen.dart' as C;
import 'Customer/Screens/FeedbackScreen.dart' as C;
import 'Customer/Screens/NotificationScreen.dart' as C;
import 'Customer/Screens/TransactionHistoryScreen.dart' as C;
import 'Customer/Screens/ServiceDetailsScreen.dart' as C;
import 'Provider/Screens/provider_dashboard_screen.dart' as P;
import 'Customer/Screens/ActiveBookingScreen.dart';

import 'Customer/Screens/ActiveBookingScreen.dart';
import 'ChatScreen.dart' show ChatScreen;
import 'Customer/Screens/MessageListScreen.dart';
// import 'Customer/Screens/ServiceDetailsScreen.dart';
import 'Customer/Screens/ServicesListingScreen.dart';
import 'Customer/Screens/CustomerDashboard.dart';
import 'HomeScreen.dart';
import 'LoginPage.dart';
import 'SignUpPage.dart';
import 'RoleSelection.dart';

// ---- COMMON ----
import 'SplashScreen.dart';



// ---- FIREBASE OPTIONS ----
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => const FirebaseOptions(
    apiKey: "YOUR_API_KEY",
    appId: "YOUR_APP_ID",
    messagingSenderId: "YOUR_MESSAGING_SENDER_ID",
    projectId: "YOUR_PROJECT_ID",
    storageBucket: "your-storage-bucket.appspot.com",
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Elite Services Hub",
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),

        // PROVIDER ROUTES
        '/home': (context) => const ProviderDashboardScreen(),
        '/add_services': (context) => const AddServicesScreen(),
        '/details_services': (context) => const MyListingScreen(),
        '/approve_services': (context) => const ApproveServicesScreen(),
        '/payment_confirmation_services': (context) => const PaymentConfirmationScreen(),
        '/activation_ads': (context) => const ActivationAdsScreen(),
        '/my_active_service': (context) => const MyActiveServiceScreen(),
        '/booking_details_service': (context) => const BookingDetailsScreen(),
        '/feedback': (context) => const P.FeedbackScreen(),
        '/notification': (context) => const P.NotificationScreen(),
        '/profile': (context) => const P.ProfileScreen(),
        '/transaction_history': (context) => const P.TransactionHistoryScreen(),
        '/message': (context) => const MessageScreen(),
        '/active_service': (context) => const ActivationServiceScreen(),
        // CUSTOMER ROUTES
        '/homescreen': (context) => HomeScreen(),
        '/login': (context) => LoginPage(),
        '/signup': (context) => SignupPage(),
        '/select_role': (context) => SelectRolePage(),
        '/Customerdashboard': (context) => CustomerDashboard(),
        '/ListingScreen': (context) => ServicesListingScreen(),
        '/ActiveBooking': (context) => ActiveBookingScreen(),
        '/MessageListScreen': (context) => MessageListScreen(),

        // '/DetailScreen': (context) {
        //   final service = ModalRoute.of(context)!.settings.arguments;
        //
        //   if (service == null) {
        //     return const Scaffold(
        //       body: Center(child: Text("Service not provided")),
        //     );
        //   }
        //
        //   return ServiceDetailsScreen(service: service as Service);
        // },

        '/DetailScreen': (context) {
          final service = ModalRoute.of(context)!.settings.arguments;

          if (service == null) {
            return const Scaffold(
              body: Center(child: Text("Service not provided")),
            );
          }

          return C.ServiceDetailsScreen(service: service as C.Service);
        },

        '/ChatScreen': (context) =>
           ChatScreen(providerName: '', providerCategory: ''),
        '/TransationScreen': (context) => C.TransactionHistoryScreen(),
        '/Feedback': (context) => C.FeedbackScreen(transactionTitle: ''),
        '/NotificationScreen': (context) => C.NotificationScreen(),
        '/ProfileScreen': (context) => C.ProfileScreen(),
      },
    );
  }
}


// // lib/main.dart (Corrected for Ambiguous Imports)
//
// import 'package:flutter/material.dart';
// import 'package:firebase_core/firebase_core.dart';
// // Note: You must ensure 'firebase_options.dart' is generated by FlutterFire CLI
//
// // Import the Service Model (required by the dashboard)
//
// import 'dart:io';
//
// // --- PROVIDER SCREENS (P-Prefix used for duplicates) ---
// import 'Provider/Screens/provider_dashboard_screen.dart';
// import 'Provider/Screens/add_services_screen.dart';
//
// import 'Provider/Screens/transaction_history_screen.dart' as P;
// import 'Provider/Screens/profile_screen.dart' as P;
// import 'Provider/Screens/notification_screen.dart' as P;
// import 'Provider/Screens/feedback_screen.dart' as P;
//
// // Provider screens without duplicates (no prefix needed)
// import 'Provider/Screens/My_Listing.dart';
// import 'Provider/Screens/message_screen.dart';
// import 'Provider/Screens/my_active_service_screen.dart';
// import 'Provider/Screens/booking_details_screen.dart';
// import 'Provider/Screens/approve_services_screen.dart';
// import 'Provider/Screens/activation_ads_screen.dart';
// import 'Provider/Screens/payment_confirmation_screen.dart';
// import 'Provider/Screens/activation_service_screen.dart'; // ActivationServiceScreen (assuming unique)
//
//
//
// // --- CUSTOMER SCREENS (C-Prefix used for duplicates) ---
// import 'ProfileScreen.dart' ;
// import 'Customer/Screen/FeedbackScreen .dart';
// import 'Customer/Screen/NotificationScreen.dart' ;
// import 'Customer/Screen/TransactionHistoryScreen .dart';
//
// // Customer screens without duplicates (no prefix needed)
// import 'Customer/Screens/ActiveBookingScreen.dart';
// import 'Customer/Screens/ChatScreen.dart';
// import 'Customer/Screens/MessageListScreen.dart';
// import 'Customer/Screens/ServiceDetailsScreen.dart';
// import 'Customer/Screens/ServicesListingScreen.dart' hide Service;
// import 'Customer/Screens/CustomerDashboard.dart' hide HomeScreen;
//
// // Other common screens
// import 'Home.dart';
// import 'Login.dart';
// import 'RoleSelection.dart';
// import 'SignUp.dart';
// import 'SplashScreen.dart';
//
// // Dummy Firebase Options (Replace with your actual firebase_options.dart file)
// class DefaultFirebaseOptions {
//   static FirebaseOptions get currentPlatform => const FirebaseOptions(
//     apiKey: "YOUR_API_KEY",
//     appId: "YOUR_APP_ID",
//     messagingSenderId: "YOUR_MESSAGING_SENDER_ID",
//     projectId: "YOUR_PROJECT_ID",
//     storageBucket: "your-storage-bucket.appspot.com",
//   );
// }
//
//
// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//
//   // Firebase Initialization (Using a try-catch for safety)
//   try {
//     await Firebase.initializeApp(
//       options: DefaultFirebaseOptions.currentPlatform,
//     );
//     debugPrint("✅ Firebase Core Initialized Successfully!");
//   } catch (e) {
//     debugPrint("❌ Firebase Initialization Failed (Using dummy options): $e");
//     // App will still run even if Firebase fails here, but real data won't work.
//   }
//
//   runApp(const MyApp());
// }
//
// class MyApp extends StatelessWidget {
//   const MyApp({super.key});
//
//   final Color tealColor = const Color(0xFF008080);
//
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'Elite_Services_Hub',
//       debugShowCheckedModeBanner: false,
//       theme: ThemeData(
//         primarySwatch: Colors.teal,
//         scaffoldBackgroundColor: const Color(0xFFF9F9F9),
//         appBarTheme: const AppBarTheme(
//           color: Colors.transparent,
//           elevation: 0,
//         ),
//         textSelectionTheme: TextSelectionThemeData(
//           cursorColor: tealColor,
//           selectionColor: tealColor.withOpacity(0.3),
//           selectionHandleColor: tealColor,
//         ),
//         colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.teal).copyWith(secondary: tealColor),
//         inputDecorationTheme: InputDecorationTheme(
//           border: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(8),
//             borderSide: BorderSide(color: Colors.grey.shade400),
//           ),
//           focusedBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(8),
//             borderSide: BorderSide(color: tealColor, width: 2),
//           ),
//           contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
//         ),
//       ),
//       initialRoute: '/',
//       routes: {
//         '/': (context) => const SplashScreen(), // This makes SplashScreen the initial screen.
//         // --- PROVIDER ROUTES (using P. prefix for shared names) ---
//         '/home': (context) => const ProviderDashboardScreen(),
//         '/add_services': (context) => const AddServicesScreen(),
//         '/details_services': (context) => const MyListingScreen(),
//         '/approve_services': (context) => const ApproveServicesScreen(),
//         '/payment_confirmation_services': (context) => const PaymentConfirmationScreen(),
//         '/activation_ads': (context) => const ActivationAdsScreen(),
//         '/my_active_service': (context) => const MyActiveServiceScreen(),
//         '/booking_details_service': (context) => const BookingDetailsScreen(),
//
//         // Use P. prefix for provider versions
//         '/feedback': (context) => const P.FeedbackScreen(),
//         '/notification': (context) => const P.NotificationScreen(),
//         '/profile': (context) => const P.ProfileScreen(),
//         '/transaction_history': (context) => const P.TransactionHistoryScreen(),
//         '/message': (context) => const MessageScreen(),
//
//         // --- CUSTOMER/COMMON ROUTES (using C. prefix for shared names) ---
//         '/homescreen': (context) => const HomeScreen(),
//         '/login': (context) => const LoginPage(),
//         '/signup': (context) => const SignupPage(),
//         '/select_role': (context) => const SelectRolePage(),
//         '/Customerdashboard': (context) => CustomerDashboard(),
//         // Alternative fix to satisfy the compiler (less recommended way):
//         '/DetailScreen': (context) {
//           // Note: This relies on the calling screen passing a Service object as argument
//           final service = ModalRoute.of(context)!.settings.arguments;
//           // Assuming 'service' is of type Service, replace Service() with the correct class name
//           if (service == null) return const Scaffold(body: Center(child: Text('Service not provided')));
//
//           return ServiceDetailsScreen(service: service as Service);
//           // Replace 'Service' with your actual model class for service details
//         },
//         // '/DetailScreen': (context) {
//         //   final service = ModalRoute.of(context)!.settings.arguments as Service;
//         //   return ServiceDetailsScreen(service: service);
//         // },
//         '/ListingScreen': (context) => ServicesListingScreen(),
//         '/ActiveBooking': (context) => ActiveBookingScreen(),
//         '/MessageListScreen': (context) => MessageListScreen(),
//          // '/ChatScreen': (context) => const ChatScreen(),
//         // '/ChatScreen': (context) =>
//         //     ChatScreen(providerName: '', providerCategory: ''),
//
//         // Use C. prefix for customer versions
//         '/TransationScreen': (context) => C.TransactionHistoryScreen(),
//         '/Feedback': (context) => C.FeedbackScreen(transactionTitle: ''),
//         '/NotificationScreen': (context) => C.NotificationScreen(),
//         '/ProfileScreen': (context) => C.ProfileScreen(),
//       },
//     );
//   }
// }