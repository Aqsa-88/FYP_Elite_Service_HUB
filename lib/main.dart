import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:elite_services_hub/firebase_options.dart';
import 'package:elite_services_hub/models/service_model.dart' as m;

// ---- PROVIDER SCREENS ----
import 'package:elite_services_hub/Provider/Screens/provider_dashboard_screen.dart';
import 'package:elite_services_hub/Provider/Screens/add_services_screen.dart';
import 'package:elite_services_hub/Provider/Screens/transaction_history_screen.dart' as prov;
import 'package:elite_services_hub/Provider/Screens/profile_screen.dart' as prov;
import 'package:elite_services_hub/Provider/Screens/notification_screen.dart' as prov;
import 'package:elite_services_hub/Provider/Screens/feedback_screen.dart' as prov;
import 'package:elite_services_hub/Provider/Screens/My_Listing.dart';
import 'package:elite_services_hub/Provider/Screens/message_screen.dart';
import 'package:elite_services_hub/Provider/Screens/my_active_service_screen.dart';
import 'package:elite_services_hub/Provider/Screens/booking_details_screen.dart';
import 'package:elite_services_hub/Provider/Screens/approve_services_screen.dart';
import 'package:elite_services_hub/Provider/Screens/activation_ads_screen.dart';
import 'package:elite_services_hub/Provider/Screens/payment_confirmation_screen.dart';
import 'package:elite_services_hub/Provider/Screens/activation_service_screen.dart';

// ---- CUSTOMER SCREENS ----
import 'package:elite_services_hub/Customer/Screens/ProfileScreen.dart' as cust;
import 'package:elite_services_hub/Customer/Screens/FeedbackScreen.dart' as cust;
import 'package:elite_services_hub/Customer/Screens/NotificationScreen.dart' as cust;
import 'package:elite_services_hub/Customer/Screens/TransactionHistoryScreen.dart' as cust;
import 'package:elite_services_hub/Customer/Screens/ServiceDetailsScreen.dart' as cust;
import 'package:elite_services_hub/Customer/Screens/ActiveBookingScreen.dart';
import 'package:elite_services_hub/Customer/Screens/PaymentScreen.dart';
import 'package:elite_services_hub/Customer/Screens/MessageListScreen.dart';
import 'package:elite_services_hub/Customer/Screens/ServicesListingScreen.dart';
import 'package:elite_services_hub/Customer/Screens/CustomerDashboard.dart';

// ---- COMMON SCREENS ----
import 'package:elite_services_hub/ChatScreen.dart';
import 'package:elite_services_hub/HomeScreen.dart';
import 'package:elite_services_hub/LoginPage.dart';
import 'package:elite_services_hub/SignupPage.dart';
import 'package:elite_services_hub/RoleSelection.dart';
import 'package:elite_services_hub/SplashScreen.dart';

import 'package:elite_services_hub/services/firestore_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Initialize Firebase Safely
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    if (e.toString().contains('duplicate-app')) {
      debugPrint("Firebase already initialized.");
    } else {
      debugPrint("Firebase Initialization Error: $e");
    }
  }

  // ✅ Global Error Handling for better diagnostics
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint("Global Error: ${details.exception}");
    if (details.stack != null) debugPrint("Stack: ${details.stack}");
  };

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setStatus(true);
  }

  @override
  void dispose() {
    _setStatus(false);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _setStatus(true);
    } else {
      _setStatus(false);
    }
  }

  void _setStatus(bool isOnline) {
    if (FirebaseAuth.instance.currentUser != null) {
      _firestoreService.updateUserStatus(isOnline);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Elite Services Hub",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        primaryColor: const Color(0xFF00675B),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00675B),
          primary: const Color(0xFF00675B),
        ),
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
        '/feedback': (context) => const prov.FeedbackScreen(),
        '/notification': (context) => const prov.NotificationScreen(),
        '/profile': (context) => const prov.ProfileScreen(),
        '/transaction_history': (context) => const prov.TransactionHistoryScreen(),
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
          if (args is m.ServiceModel) {
            return cust.ServiceDetailsScreen(service: args);
          }
          return const Scaffold(body: Center(child: Text("Data Error")));
        },

        '/ChatScreen': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
          return ChatScreen(
            receiverId: args?['receiverId'] ?? '',
            receiverName: args?['receiverName'] ?? 'Chat',
            receiverImage: args?['receiverImage'],
            serviceId: args?['serviceId'],
            serviceTitle: args?['serviceTitle'],
          );
        },
        '/TransationScreen': (context) => const cust.TransactionHistoryScreen(),
        '/Feedback': (context) => cust.FeedbackScreen(transactionTitle: ''),
        '/NotificationScreen': (context) => const cust.NotificationScreen(),
        '/ProfileScreen': (context) => const cust.ProfileScreen(),
      },
    );
  }
}
