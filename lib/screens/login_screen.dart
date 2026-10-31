import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../services/api_service.dart';
import '../widgets/app_toast.dart';
import '../widgets/sweet_alert.dart';
import 'main_navigation_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    FocusScope.of(context).unfocus();

    try {
      final response = await ApiService.login(
        _emailController.text,
        _passwordController.text,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      AppToast.show(
        context,
        message: '¡Bienvenido! Has iniciado sesión correctamente',
        type: ToastType.success,
      );

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => MainNavigationScreen(
            userEmail: response.correo,
            userRole: response.rol,
          ),
        ),
      );
    } on InvalidCredentialsException {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showError(
        context,
        title: 'Credenciales Incorrectas',
        message: 'El correo electrónico o la contraseña ingresados son incorrectos. Por favor, verifica tus datos e inténtalo nuevamente.',
        confirmBtnText: 'Intentar de nuevo',
      );
    } on BadRequestException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showWarning(
        context,
        title: 'Datos Inválidos',
        message: e.message,
        confirmBtnText: 'Revisar',
      );
    } on UnauthorizedRoleException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showWarning(
        context,
        title: 'Acceso Restringido',
        message:
            'Esta aplicación es de uso exclusivo para Representantes y Operadores con permiso de check-in.\n\nTu rol actual (${e.role}) no tiene autorización para ingresar a EventhivePASS.',
        confirmBtnText: 'Entendido',
      );
    } on NoCheckinPermissionException {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showWarning(
        context,
        title: 'Permiso Denegado',
        message: 'Tu cuenta de Operador no cuenta con el permiso requerido de "CHECK_IN" para validar boletos.\n\nSolicita a tu Representante que te active este permiso en el sistema.',
        confirmBtnText: 'Entendido',
      );
    } on AccountDisabledException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showError(
        context,
        title: 'Cuenta Inactiva',
        message: e.message,
        confirmBtnText: 'Entendido',
      );
    } on NoInternetException {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showInfo(
        context,
        title: 'Sin Conexión',
        message: 'No se pudo conectar con los servidores de EventHive. Verifica tu conexión a internet o datos móviles e intenta de nuevo.',
        confirmBtnText: 'Aceptar',
      );
    } on ServerTimeoutException {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showWarning(
        context,
        title: 'Tiempo Agotado',
        message: 'El servidor tardó demasiado en responder. Por favor, intenta de nuevo en unos momentos.',
        confirmBtnText: 'Aceptar',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (e.statusCode == 400) {
        await SweetAlert.showWarning(
          context,
          title: 'Solicitud Inválida',
          message: ApiService.friendlyBadRequestMessage(
            e.message,
            defaultMsg: 'No se pudo procesar el inicio de sesión. Por favor verifica tus credenciales.',
          ),
          confirmBtnText: 'Entendido',
        );
      } else {
        await SweetAlert.showError(
          context,
          title: 'Error de Inicio de Sesión',
          message: e.message,
          confirmBtnText: 'Entendido',
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showError(
        context,
        title: 'Error Inesperado',
        message: e.toString(),
        confirmBtnText: 'Entendido',
      );
    } finally {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // 1. Fondo base con gradiente radial oscuro sutil
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -0.2),
                  radius: 1.2,
                  colors: [
                    Color(0xFF141A26),
                    AppColors.background,
                  ],
                ),
              ),
            ),
          ),

          // 2. Hexágonos geométricos dorados ámbar vibrantes y nítidos en el fondo
          Positioned.fill(
            child: CustomPaint(
              size: size,
              painter: _HexagonBackgroundPainter(),
            ),
          ),

          // 3. Contenido principal del Login centrado
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Logo circular con resplandor dorado ámbar
                        Center(
                          child: Container(
                            width: 92,
                            height: 92,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.surface,
                              border: Border.all(
                                color: AppColors.primary,
                                width: 2.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 30,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Image.asset(
                              'assets/images/logo.png',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(
                                    Icons.confirmation_number_rounded,
                                    color: AppColors.primary,
                                    size: 44,
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Título de la App: "Event" en blanco y "HivePASS" en dorado ámbar
                        RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            text: 'Event',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                            children: [
                              TextSpan(
                                text: 'HivePASS',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Control de Accesos y Validación de Boletos',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 36),

                        // Tarjeta contenedora de los campos de entrada
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.surface.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: AppColors.border,
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.6),
                                blurRadius: 28,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Campo 1: Correo Electrónico
                              const Text(
                                'Correo Electrónico',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                autocorrect: false,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'operador@eventhive.com',
                                  prefixIcon: Icon(
                                    Icons.alternate_email_rounded,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Por favor ingresa tu correo electrónico';
                                  }
                                  if (!RegExp(
                                    r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                                  ).hasMatch(value.trim())) {
                                    return 'Ingresa un correo electrónico válido';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),

                              // Campo 2: Contraseña
                              const Text(
                                'Contraseña',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                                decoration: InputDecoration(
                                  hintText: '••••••••',
                                  prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: AppColors.textSecondary,
                                      size: 20,
                                    ),
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Por favor ingresa tu contraseña';
                                  }
                                  if (value.length < 4) {
                                    return 'La contraseña debe tener al menos 4 caracteres';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 26),

                              // Botón de acción: "Acceder al Escáner"
                              SizedBox(
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _handleLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.black,
                                    disabledBackgroundColor: AppColors.primary
                                        .withValues(alpha: 0.5),
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 22,
                                          width: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            valueColor: AlwaysStoppedAnimation(
                                              Colors.black,
                                            ),
                                          ),
                                        )
                                      : const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'Acceder al Escáner',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                            SizedBox(width: 8),
                                            Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 19,
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dibuja múltiples hexágonos geométricos dorados ámbar muy visibles con resplandor dorado
class _HexagonBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Pinturas de resplandor (glow)
    final glowPaintStrong = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    final glowPaintMedium = Paint()
      ..color = AppColors.primaryLight.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    // Pinturas principales nítidas y vibrantes en dorado ámbar
    final strokeStrong = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8;

    final strokeMedium = Paint()
      ..color = AppColors.primaryLight.withValues(alpha: 0.76)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final strokeSubtle = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.52)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    // Relleno suave translúcido dorado ámbar
    final fillSubtle = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.07)
      ..style = PaintingStyle.fill;

    // Nodos/puntos dorados
    final dotPaintBright = Paint()
      ..color = AppColors.primaryLight
      ..style = PaintingStyle.fill;

    final dotGlow = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    // 1. Hexágono grande inferior derecho con resplandor y relleno
    final p1 = Offset(w * 0.84, h * 0.74);
    _drawHexagon(canvas, p1, 115, fillSubtle);
    _drawHexagon(canvas, p1, 115, glowPaintStrong);
    _drawHexagon(canvas, p1, 115, strokeStrong);

    // 2. Hexágono anidado más pequeño dentro del inferior derecho
    _drawHexagon(canvas, p1, 62, strokeSubtle);

    // 3. Hexágono superior derecho visible
    final p2 = Offset(w * 0.86, h * 0.17);
    _drawHexagon(canvas, p2, 68, fillSubtle);
    _drawHexagon(canvas, p2, 68, glowPaintMedium);
    _drawHexagon(canvas, p2, 68, strokeMedium);

    // 4. Hexágono mediano en la parte inferior izquierda
    final p3 = Offset(w * 0.16, h * 0.82);
    _drawHexagon(canvas, p3, 86, fillSubtle);
    _drawHexagon(canvas, p3, 86, glowPaintMedium);
    _drawHexagon(canvas, p3, 86, strokeStrong);

    // 5. Hexágono superior izquierdo elegante
    final p4 = Offset(w * 0.12, h * 0.24);
    _drawHexagon(canvas, p4, 56, fillSubtle);
    _drawHexagon(canvas, p4, 56, glowPaintMedium);
    _drawHexagon(canvas, p4, 56, strokeMedium);

    // 6. Hexágono central superior flotante
    final p5 = Offset(w * 0.50, h * 0.08);
    _drawHexagon(canvas, p5, 48, strokeSubtle);

    // 7. Líneas de circuito geométrico conectadas
    final linePaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.40)
      ..strokeWidth = 1.4;

    canvas.drawLine(Offset(w * 0.86, h * 0.23), Offset(w * 0.94, h * 0.32), linePaint);
    canvas.drawLine(Offset(w * 0.12, h * 0.29), Offset(w * 0.05, h * 0.38), linePaint);
    canvas.drawLine(Offset(w * 0.22, h * 0.76), Offset(w * 0.34, h * 0.76), linePaint);

    // 8. Puntos y nodos dorados brillantes
    void drawGlowDot(Offset pos, double r) {
      canvas.drawCircle(pos, r + 2.5, dotGlow);
      canvas.drawCircle(pos, r, dotPaintBright);
    }

    drawGlowDot(Offset(w * 0.94, h * 0.32), 3.0);
    drawGlowDot(Offset(w * 0.05, h * 0.38), 3.0);
    drawGlowDot(Offset(w * 0.34, h * 0.76), 3.2);
    drawGlowDot(Offset(w * 0.46, h * 0.88), 2.5);
    drawGlowDot(Offset(w * 0.74, h * 0.28), 2.4);
  }

  /// Traza un hexágono regular centrado en `center` con radio `radius` y orientación vertical de panal
  void _drawHexagon(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - (math.pi / 2);
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
