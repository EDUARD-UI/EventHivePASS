import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/splash_screen.dart';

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
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  runApp(const EventhivePassApp());
}

class EventhivePassApp extends StatelessWidget {
  final bool? initialIsLoggedIn;
  final String? userEmail;
  final String? userRole;

  const EventhivePassApp({
    super.key,
    this.initialIsLoggedIn,
    this.userEmail,
    this.userRole,
  });

  @override
  Widget build(BuildContext context) {
    Widget homeWidget;
    if (initialIsLoggedIn == true) {
      homeWidget = MainNavigationScreen(
        userEmail: userEmail ?? '',
        userRole: userRole,
      );
    } else if (initialIsLoggedIn == false) {
      homeWidget = const LoginScreen();
    } else {
      homeWidget = const SplashScreen();
    }

    return MaterialApp(
      title: 'EventhivePASS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: homeWidget,
    );
  }
}
