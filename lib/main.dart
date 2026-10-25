import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/scanner_screen.dart';
import 'services/auth_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Dark navigation and status bar style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Check persisted session
  final bool isLoggedIn = await AuthStorage.hasValidSession();
  final String? email = await AuthStorage.getEmail();
  final String? role = await AuthStorage.getRole();

  runApp(
    EventhivePassApp(
      initialIsLoggedIn: isLoggedIn,
      userEmail: email ?? '',
      userRole: role ?? '',
    ),
  );
}

class EventhivePassApp extends StatelessWidget {
  final bool initialIsLoggedIn;
  final String userEmail;
  final String userRole;

  const EventhivePassApp({
    super.key,
    required this.initialIsLoggedIn,
    required this.userEmail,
    required this.userRole,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EventhivePASS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: initialIsLoggedIn
          ? ScannerScreen(
              userEmail: userEmail,
              userRole: userRole,
            )
          : const LoginScreen(),
    );
  }
}
