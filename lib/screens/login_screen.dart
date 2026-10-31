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
        message: '¡Bienvenido! Has ingresado correctamente',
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
    } on InvalidCredentialsException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showError(
        context,
        title: 'Datos Incorrectos',
        message: e.message,
        confirmBtnText: 'Intentar de nuevo',
      );
    } on BadRequestException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showWarning(
        context,
        title: 'Verifica los Datos',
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
            'Esta aplicación es de uso exclusivo para Representantes y Operadores autorizados.\n\nTu rol actual (${e.role}) no tiene autorización para ingresar.',
        confirmBtnText: 'Entendido',
      );
    } on NoCheckinPermissionException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showWarning(
        context,
        title: 'Permiso Denegado',
        message: e.message,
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
    } on NoInternetException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showInfo(
        context,
        title: 'Sin Conexión',
        message: e.message,
        confirmBtnText: 'Aceptar',
      );
    } on ServerTimeoutException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showWarning(
        context,
        title: 'Tiempo Agotado',
        message: e.message,
        confirmBtnText: 'Aceptar',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showError(
        context,
        title: 'No se pudo ingresar',
        message: ApiService.friendlyErrorMessage(
          e.message,
          defaultMsg: 'Por favor verifica tus datos e inténtalo nuevamente.',
        ),
        confirmBtnText: 'Entendido',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SweetAlert.showError(
        context,
        title: 'Ocurrió un inconveniente',
        message: ApiService.friendlyErrorMessage(
          e.toString(),
          defaultMsg: 'Por favor, intenta de nuevo en unos momentos.',
        ),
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Fondo limpio con gradiente sutil elegante
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -0.3),
                  radius: 1.3,
                  colors: [
                    Color(0xFF192233),
                    AppColors.background,
                  ],
                ),
              ),
            ),
          ),

          // Contenido principal del Login centrado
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
                        // Logo circular con brillo ámbar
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

                        // Título de la App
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
