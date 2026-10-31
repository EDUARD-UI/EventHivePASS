import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_theme.dart';
import '../services/auth_storage.dart';
import 'login_screen.dart';
import 'main_navigation_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _expandController;

  late final Animation<double> _circleFadeIn;
  late final Animation<double> _textScale;
  late final Animation<double> _expandAnimation;

  bool _isNavigating = false;
  bool _isLoggedIn = false;
  String _userEmail = '';
  String _userRole = '';

  @override
  void initState() {
    super.initState();

    // 1. Fase de aparición inicial del círculo azul y texto sobre fondo blanco
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _circleFadeIn = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeOutBack,
    );

    _textScale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _introController, curve: Curves.easeOutCubic),
    );

    // 2. Fase de expansión del círculo azul oscuro cubriendo toda la pantalla
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _expandAnimation = CurvedAnimation(
      parent: _expandController,
      curve: Curves.easeInOutCubic,
    );

    _startAnimationSequence();
  }

  Future<void> _startAnimationSequence() async {
    // Verificar sesión mientras la animación corre
    final sessionFuture = _checkSession();

    // Iniciar aparición del círculo
    await _introController.forward();

    // Pausa visual como intro de video
    await Future.delayed(const Duration(milliseconds: 650));

    // Expandir el círculo azul oscuro hasta cubrir toda la pantalla blanca
    if (mounted) {
      await _expandController.forward();
    }

    // Esperar a que la sesión esté lista
    await sessionFuture;

    if (!mounted || _isNavigating) return;
    _isNavigating = true;

    // Transición suave hacia LoginScreen o MainNavigationScreen
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (context, animation, secondaryAnimation) {
          return _isLoggedIn
              ? MainNavigationScreen(userEmail: _userEmail, userRole: _userRole)
              : const LoginScreen();
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
    );
  }

  Future<void> _checkSession() async {
    try {
      _isLoggedIn = await AuthStorage.hasValidSession();
      _userEmail = await AuthStorage.getEmail() ?? '';
      _userRole = await AuthStorage.getRole() ?? '';
    } catch (_) {
      _isLoggedIn = false;
    }
  }

  @override
  void dispose() {
    _introController.dispose();
    _expandController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final maxRadius = math.sqrt(size.width * size.width + size.height * size.height);
    const initialCircleRadius = 115.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          alignment: Alignment.center,
          children: [
            // Círculo azul oscuro que se agranda hasta cubrir todo el fondo
            AnimatedBuilder(
              animation: Listenable.merge([_introController, _expandController]),
              builder: (context, child) {
                final introProgress = _circleFadeIn.value;
                final expandProgress = _expandAnimation.value;

                // El radio crece desde el tamaño inicial hasta superar la diagonal de la pantalla
                final currentRadius = (initialCircleRadius * introProgress) +
                    ((maxRadius - initialCircleRadius) * expandProgress);

                return CustomPaint(
                  size: size,
                  painter: _ExpandingCirclePainter(
                    radius: currentRadius.clamp(0.0, maxRadius),
                    color: AppColors.background,
                  ),
                );
              },
            ),

            // Contenido central: Logo y texto Event (blanco) Hive (dorado ámbar)
            AnimatedBuilder(
              animation: Listenable.merge([_introController, _expandController]),
              builder: (context, child) {
                final introVal = _circleFadeIn.value;
                final textScaleVal = _textScale.value;
                final expandVal = _expandAnimation.value;

                // Transición sutil de tamaño y posición al expandir
                return Opacity(
                  opacity: introVal.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: textScaleVal + (expandVal * 0.12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Icono hexagonal de ticket EventHive
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.surface,
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.6),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.35),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(12),
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => const Icon(
                              Icons.confirmation_number_rounded,
                              color: AppColors.primary,
                              size: 32,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Nombre de la app: "Event" en blanco y "Hive" en dorado ámbar
                        RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            text: 'Event',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                            children: [
                              TextSpan(
                                text: 'Hive',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandingCirclePainter extends CustomPainter {
  final double radius;
  final Color color;

  _ExpandingCirclePainter({
    required this.radius,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (radius <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _ExpandingCirclePainter oldDelegate) {
    return oldDelegate.radius != radius || oldDelegate.color != color;
  }
}
