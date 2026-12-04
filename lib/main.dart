import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/firebase_options.dart';
import 'package:elite_services_hub/models/service_model.dart' as m;
import 'package:elite_services_hub/theme/app_theme.dart';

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
import 'package:elite_services_hub/Customer/Screens/OnboardingScreen.dart';
import 'package:elite_services_hub/Customer/Screens/CartScreen.dart';
import 'package:elite_services_hub/services/cart_service.dart';
import 'package:elite_services_hub/utils/app_strings.dart';

// ---- COMMON SCREENS ----
import 'package:elite_services_hub/ChatScreen.dart';
import 'package:elite_services_hub/HomeScreen.dart';
import 'package:elite_services_hub/LoginPage.dart';
import 'package:elite_services_hub/SignupPage.dart';
import 'package:elite_services_hub/RoleSelection.dart';
import 'package:elite_services_hub/SplashScreen.dart';

import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/services/auth_service.dart';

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

  await ThemeController.init();
  await LocaleController.init();
  await CartService.instance.init();
  await AuthService.hydrateLoginGuard();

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
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<Locale>(
          valueListenable: LocaleController.locale,
          builder: (context, appLocale, _) {
            return MaterialApp(
              title: "Elite Services Hub",
              debugShowCheckedModeBanner: false,
              locale: appLocale,
              builder: (ctx, child) => AppLocaleScope(
                notifier: LocaleController.locale,
                child: Directionality(
                  textDirection: appLocale.languageCode == 'ur'
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: themeMode,
              initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/onboarding': (context) => const OnboardingScreen(),

        // PROVIDER ROUTES (Role-Guarded)
        '/home': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const ProviderDashboardScreen(),
            ),
        '/add_services': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const AddServicesScreen(),
            ),
        '/details_services': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const MyListingScreen(),
            ),
        '/approve_services': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const ApproveServicesScreen(),
            ),
        '/payment_confirmation_services': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const PaymentConfirmationScreen(),
            ),
        '/activation_ads': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const ActivationAdsScreen(),
            ),
        '/my_active_service': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: MyActiveServiceScreen(),
            ),
        '/booking_details_service': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const BookingDetailsScreen(),
            ),
        '/feedback': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const prov.FeedbackScreen(),
            ),
        '/notification': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const prov.NotificationScreen(),
            ),
        '/profile': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const prov.ProfileScreen(),
            ),
        '/transaction_history': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const prov.TransactionHistoryScreen(),
            ),
        '/message': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const MessageScreen(),
            ),
        '/active_service': (context) => _RoleGuard(
              allowedRoles: const {'serviceprovider', 'service provider'},
              child: const ActivationServiceScreen(),
            ),

        // CUSTOMER ROUTES (Role-Guarded)
        '/homescreen': (context) => HomeScreen(),
        '/browse': (context) => const ServicesListingScreen(guestMode: true),
        '/login': (context) => const LoginPage(),
        '/signup': (context) => const SignupPage(),
        '/select_role': (context) => const SelectRolePage(),
        '/Customerdashboard': (context) => _RoleGuard(
              allowedRoles: const {'customer'},
              child: CustomerDashboard(),
            ),
        '/ListingScreen': (context) => _RoleGuard(
              allowedRoles: const {'customer'},
              child: ServicesListingScreen(),
            ),
        '/ActiveBooking': (context) => _RoleGuard(
              allowedRoles: const {'customer'},
              child: ActiveBookingScreen(),
            ),
        '/MessageListScreen': (context) => _RoleGuard(
              allowedRoles: const {'customer'},
              child: MessageListScreen(),
            ),
        '/PaymentScreen': (context) => _RoleGuard(
              allowedRoles: const {'customer'},
              child: PaymentScreen(),
            ),
        '/cart': (context) => _RoleGuard(
              allowedRoles: const {'customer'},
              child: const CartScreen(),
            ),

        // Dynamic Route for Details (supports Guest Browse + Authenticated Customer)
        '/DetailScreen': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          if (args is m.ServiceModel) {
            if (FirebaseAuth.instance.currentUser == null) {
              return cust.ServiceDetailsScreen(service: args);
            }
            return _RoleGuard(
              allowedRoles: const {'customer'},
              child: cust.ServiceDetailsScreen(service: args),
            );
          }
          return const Scaffold(body: Center(child: Text("Data Error")));
        },

        '/ChatScreen': (context) {
          final rawArgs = ModalRoute.of(context)?.settings.arguments;
          final args = rawArgs is Map ? Map<String, dynamic>.from(rawArgs) : null;
          return _RoleGuard(
            allowedRoles: const {'customer', 'serviceprovider', 'service provider', 'admin'},
            child: ChatScreen(
              receiverId: args?['receiverId']?.toString() ?? '',
              receiverName: args?['receiverName']?.toString() ?? 'Chat',
              receiverImage: args?['receiverImage']?.toString(),
              serviceId: args?['serviceId']?.toString(),
              serviceTitle: args?['serviceTitle']?.toString(),
            ),
          );
        },
        '/TransationScreen': (context) => _RoleGuard(
              allowedRoles: const {'customer'},
              child: const cust.TransactionHistoryScreen(),
            ),
        '/Feedback': (context) => _RoleGuard(
              allowedRoles: const {'customer'},
              child: cust.FeedbackScreen(transactionTitle: ''),
            ),
        '/NotificationScreen': (context) => _RoleGuard(
              allowedRoles: const {'customer'},
              child: const cust.NotificationScreen(),
            ),
        '/ProfileScreen': (context) => _RoleGuard(
              allowedRoles: const {'customer'},
              child: const cust.ProfileScreen(),
            ),
          },
        );
          },
        );
      },
    );
  }
}

class _RoleGuard extends StatelessWidget {
  final Set<String> allowedRoles;
  final Widget child;

  const _RoleGuard({
    required this.allowedRoles,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const LoginPage();
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          if (FirebaseAuth.instance.currentUser == null) {
            return const LoginPage();
          }
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.textMuted),
                    const SizedBox(height: 12),
                    Text(
                      'Unable to verify account right now.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13.5, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        AuthService().signOut();
                        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
                      },
                      child: const Text('Back to Login'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final data = snapshot.data?.data();
        if (data?['isSuspended'] == true) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            AuthService().signOut();
          });
          return const LoginPage();
        }
        final role = AuthService.normalizeRole(data?['role']?.toString());
        if (allowedRoles.contains(role)) {
          return child;
        }
        if (role == 'customer') {
          return const CustomerDashboard();
        }
        if (role == 'serviceprovider') {
          return const ProviderDashboardScreen();
        }
        if (role.isEmpty && user.uid.isNotEmpty) {
          return const SelectRolePage();
        }
        return const LoginPage();
      },
    );
  }
}
