import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import 'profile_screen.dart';
import 'scanner_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final String userEmail;
  final String? userRole;
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    required this.userEmail,
    this.userRole,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with SingleTickerProviderStateMixin {
  late int _currentIndex;
  late final AnimationController _animController;
  late final Animation<double> _curveAnimation;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      value: widget.initialIndex == 0 ? 0.0 : 1.0,
    );

    _curveAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _onTabSelected(int index) {
    if (_currentIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);

    if (index == 0) {
      _animController.animateTo(0.0);
    } else {
      _animController.animateTo(1.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          ScannerScreen(
            userEmail: widget.userEmail,
            userRole: widget.userRole,
            isEmbeddedInNavigation: true,
          ),
          ProfileScreen(
            userEmail: widget.userEmail,
            userRole: widget.userRole,
            onBackToScanner: () => _onTabSelected(0),
          ),
        ],
      ),
      bottomNavigationBar: _buildCurvedFooterBar(),
    );
  }

  Widget _buildCurvedFooterBar() {
    final size = MediaQuery.of(context).size;
    final w = size.width;

    // Posiciones horizontales de los 2 elementos (Escáner y Perfil)
    final leftX = w * 0.28;
    final rightX = w * 0.72;

    const barColor = Color(0xFF252C3E); // Color elegante idéntico a la referencia
    const barHeight = 84.0;

    return AnimatedBuilder(
      animation: _curveAnimation,
      builder: (context, child) {
        final progress = _curveAnimation.value;
        final currentX = lerpDouble(leftX, rightX, progress)!;

        return SizedBox(
          width: w,
          height: barHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 1. Fondo con silueta recortada en ola suave (Scooped Wave Painter)
              Positioned.fill(
                child: CustomPaint(
                  painter: _ScoopedBarPainter(
                    notchX: currentX,
                    barColor: barColor,
                  ),
                ),
              ),

              // 2. Iconos inactivos con etiquetas en sus posiciones
              Positioned(
                top: 24,
                left: 0,
                right: 0,
                bottom: 0,
                child: Row(
                  children: [
                    // Opción 0: Escáner
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _onTabSelected(0),
                        child: Opacity(
                          opacity: (1.0 - progress).clamp(0.0, 1.0) == 1.0
                              ? 0.0
                              : (1.0 - progress * 1.5).clamp(0.3, 0.9),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.qr_code_scanner_rounded,
                                color: Colors.white70,
                                size: 24,
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Escáner',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Opción 1: Perfil
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _onTabSelected(1),
                        child: Opacity(
                          opacity: progress == 1.0
                              ? 0.0
                              : ((1.0 - progress) * 1.5).clamp(0.3, 0.9),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.person_outline_rounded,
                                color: Colors.white70,
                                size: 24,
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Perfil',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 3. Botón flotante circular animado (idéntico al de la imagen de referencia)
              Positioned(
                left: currentX - 27,
                top: 2,
                child: GestureDetector(
                  onTap: () => _onTabSelected(progress < 0.5 ? 0 : 1),
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: barColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        progress < 0.5
                            ? Icons.qr_code_scanner_rounded
                            : Icons.person_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),

              // 4. Etiqueta activa debajo del botón circular
              Positioned(
                left: currentX - 40,
                width: 80,
                bottom: 8,
                child: Text(
                  progress < 0.5 ? 'Escáner' : 'Perfil',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Dibuja el contorno con curvatura suave recortada (scoop) para el botón circular activo
class _ScoopedBarPainter extends CustomPainter {
  final double notchX;
  final Color barColor;

  _ScoopedBarPainter({
    required this.notchX,
    required this.barColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = barColor
      ..style = PaintingStyle.fill;

    final path = Path();
    const barTop = 18.0;
    const depth = 32.0;
    const halfWidth = 38.0;

    // Inicio en la esquina superior izquierda con curvatura redondeada
    path.moveTo(0, barTop + 14);
    path.quadraticBezierTo(0, barTop, 16, barTop);

    // Borde plano izquierdo hacia el inicio de la hendidura
    path.lineTo(notchX - halfWidth - 14, barTop);

    // Curva cúbica bezier suave hacia la base de la hendidura
    path.cubicTo(
      notchX - halfWidth + 4,
      barTop,
      notchX - halfWidth + 6,
      barTop + depth,
      notchX,
      barTop + depth,
    );

    // Curva cúbica bezier suave subiendo desde la hendidura
    path.cubicTo(
      notchX + halfWidth - 6,
      barTop + depth,
      notchX + halfWidth - 4,
      barTop,
      notchX + halfWidth + 14,
      barTop,
    );

    // Borde plano derecho hacia la esquina superior derecha
    path.lineTo(size.width - 16, barTop);
    path.quadraticBezierTo(size.width, barTop, size.width, barTop + 14);

    // Cierre hacia el borde inferior de la pantalla
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    // Sombra superior suave
    canvas.drawShadow(
      path,
      Colors.black.withValues(alpha: 0.5),
      8,
      false,
    );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ScoopedBarPainter oldDelegate) {
    return oldDelegate.notchX != notchX || oldDelegate.barColor != barColor;
  }
}
