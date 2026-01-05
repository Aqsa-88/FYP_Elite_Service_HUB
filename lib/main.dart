import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:elite_services_hub/firebase_options.dart';
import 'package:elite_services_hub/models/service.dart' as C;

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
import 'Customer/Screens/ActiveBookingScreen.dart';
import 'Customer/Screens/PaymentScreen.dart';
import 'Customer/Screens/MessageListScreen.dart';
import 'Customer/Screens/ServicesListingScreen.dart';
import 'Customer/Screens/CustomerDashboard.dart';

// ---- COMMON SCREENS ----
import 'ChatScreen.dart' show ChatScreen;
import 'HomeScreen.dart';
import 'LoginPage.dart';
import 'SignupPage.dart';
import 'RoleSelection.dart';
import 'SplashScreen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Initialize Firebase Safely
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } else {
      Firebase.app(); // Use existing app
    }
  } catch (e) {
    debugPrint("Firebase Initialization Error: $e");
  }

  // ✅ Initialize App Check
  try {
    await FirebaseAppCheck.instance.activate(
      androidProvider: AndroidProvider.debug,
    );
  } catch (e) {
    debugPrint("AppCheck Initialization Error: $e");
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Elite Services Hub",
      debugShowCheckedModeBanner: false,
      // Define a basic theme to avoid null errors if standard widgets look for one
      theme: ThemeData(
        useMaterial3: true,
        primarySwatch: Colors.teal,
        scaffoldBackgroundColor: Colors.white,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),

        // PROVIDER ROUTES
        '/home': (context) => const ProviderDashboardScreen(),
        '/add_services': (context) => const AddServicesScreen(),
        '/details_services': (context) => const MyListingScreen(),
        '/approve_services': (context) => const ApproveServicesScreen(),
        '/payment_confirmation_services': (context) =>
            const PaymentConfirmationScreen(),
        '/activation_ads': (context) => const ActivationAdsScreen(),
        '/my_active_service': (context) => MyActiveServiceScreen(),
        '/booking_details_service': (context) => const BookingDetailsScreen(),
        '/feedback': (context) => const P.FeedbackScreen(),
        '/notification': (context) => const P.NotificationScreen(),
        '/profile': (context) => const P.ProfileScreen(),
        '/transaction_history': (context) => const P.TransactionHistoryScreen(),
        '/message': (context) => const MessageScreen(),
        '/active_service': (context) => const ActivationServiceScreen(),

        // CUSTOMER ROUTES
        '/homescreen': (context) => HomeScreen(),
        '/login': (context) => const LoginPage(),
        '/signup': (context) => const SignupPage(),
        '/select_role': (context) => const SelectRolePage(),
        '/Customerdashboard': (context) => CustomerDashboard(),
        '/ListingScreen': (context) => ServicesListingScreen(),
        '/ActiveBooking': (context) => ActiveBookingScreen(),
        '/MessageListScreen': (context) => MessageListScreen(),
        '/PaymentScreen': (context) => PaymentScreen(),

        // Dynamic Route for Details
        '/DetailScreen': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          if (args is C.Service) {
            return C.ServiceDetailsScreen(service: args);
          }
          return const Scaffold(body: Center(child: Text("Data Error")));
        },

        '/ChatScreen': (context) =>
            ChatScreen(providerName: '', providerCategory: ''),
        '/TransationScreen': (context) => const C.TransactionHistoryScreen(),
        '/Feedback': (context) => C.FeedbackScreen(transactionTitle: ''),
        '/NotificationScreen': (context) => const C.NotificationScreen(),
        '/ProfileScreen': (context) => const C.ProfileScreen(),
      },
    );
  }
}
