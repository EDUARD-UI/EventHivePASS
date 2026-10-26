import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../services/api_service.dart';
import '../widgets/app_toast.dart';
import '../widgets/sweet_alert.dart';
import 'scanner_screen.dart';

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
          builder: (_) => ScannerScreen(
            userEmail: response.correo,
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
    } on UnauthorizedRoleException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showWarning(
        context,
        title: 'Acceso Restringido',
        message: 'Esta aplicación es de uso exclusivo para Representantes y Operadores con permiso de check-in.\n\nTu rol actual (${e.role}) no tiene autorización para ingresar a EventhivePASS.',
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
      await SweetAlert.showError(
        context,
        title: 'Error de Inicio de Sesión',
        message: e.message,
        confirmBtnText: 'Entendido',
      );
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
          // Fondo geométrico con hexágonos completos dorados ámbar como en la referencia
          Positioned.fill(
            child: CustomPaint(
              size: size,
              painter: _HexagonBackgroundPainter(),
            ),
          ),

          // Gradiente sutil para garantizar legibilidad del formulario
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.1,
                  colors: [
                    AppColors.background.withValues(alpha: 0.65),
                    AppColors.background.withValues(alpha: 0.92),
                  ],
                ),
              ),
            ),
          ),

          // Contenido principal del Login centrado
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Logo circular con brillo dorado ámbar
                        Center(
                          child: Container(
                            width: 92,
                            height: 92,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.surface,
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.6),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.28),
                                  blurRadius: 28,
                                  spreadRadius: 3,
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Image.asset(
                              'assets/images/logo.png',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) => const Icon(
                                Icons.confirmation_number_rounded,
                                color: AppColors.primary,
                                size: 44,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Título de la App: "Event" en blanco y "HivePASS" en dorado ámbar (una sola palabra)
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
                            color: AppColors.surface.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: AppColors.border,
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.45),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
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
                                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value.trim())) {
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
                                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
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
                                    disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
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
                                            valueColor: AlwaysStoppedAnimation(Colors.black),
                                          ),
                                        )
                                      : const Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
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
                                            Icon(Icons.arrow_forward_rounded, size: 19),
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

/// Dibuja múltiples hexágonos geométricos completos en dorado ámbar inspirados en el banner de EventHive
class _HexagonBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Pinturas para los bordes dorados ámbar con diferentes niveles de opacidad
    final paintStrong = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final paintMedium = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final paintSubtle = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Puntos dorados brillantes (estilo nodos de la referencia)
    final dotPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    // 1. Hexágono completo grande en la esquina inferior derecha
    _drawHexagon(canvas, Offset(w * 0.82, h * 0.72), 110, paintStrong);

    // 2. Hexágono completo mediano en la parte superior derecha (como en la referencia)
    _drawHexagon(canvas, Offset(w * 0.88, h * 0.16), 64, paintMedium);

    // 3. Hexágono completo mediano en la parte inferior izquierda
    _drawHexagon(canvas, Offset(w * 0.22, h * 0.84), 85, paintMedium);

    // 4. Hexágono sutil en la parte superior izquierda
    _drawHexagon(canvas, Offset(w * 0.14, h * 0.26), 48, paintSubtle);

    // 5. Hexágono central de fondo muy sutil
    _drawHexagon(canvas, Offset(w * 0.52, h * 0.10), 55, paintSubtle);

    // 6. Nodos/puntos dorados flotantes sutiles
    canvas.drawCircle(Offset(w * 0.44, h * 0.80), 3.0, dotPaint);
    canvas.drawCircle(Offset(w * 0.68, h * 0.28), 2.2, dotPaint);
    canvas.drawCircle(Offset(w * 0.28, h * 0.45), 2.0, dotPaint);
  }

  /// Traza un hexágono regular centrado en `center` con radio `radius` y orientación vertical
  void _drawHexagon(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (int i = 0; i < 6; i++) {
      // Ángulo con punta hacia arriba (orientación regular de panal)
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
