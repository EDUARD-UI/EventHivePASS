import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/theme/app_theme.dart';
import '../models/auth_models.dart';
import '../services/api_service.dart';
import '../services/auth_storage.dart';
import '../widgets/app_toast.dart';
import '../widgets/sweet_alert.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String userEmail;
  final String? userRole;
  final VoidCallback? onBackToScanner;

  const ProfileScreen({
    super.key,
    required this.userEmail,
    this.userRole,
    this.onBackToScanner,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _picker = ImagePicker();

  UserSession? _profile;
  File? _newAvatarFile;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.userEmail;
    _loadProfileData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileData() async {
    // 1. Mostrar inmediatamente datos cacheados
    final cached = await AuthStorage.getCachedProfile();
    if (cached != null && mounted) {
      setState(() {
        _profile = cached;
        _nameController.text = cached.nombre;
        _emailController.text = cached.correo.isNotEmpty ? cached.correo : widget.userEmail;
        _phoneController.text = cached.telefono ?? '';
      });
    }

    try {
      // 2. Actualizar desde la API
      final profile = await ApiService.getProfile();
      if (!mounted) return;

      setState(() {
        _profile = profile;
        _nameController.text = profile.nombre;
        _emailController.text = profile.correo.isNotEmpty ? profile.correo : widget.userEmail;
        _phoneController.text = profile.telefono ?? '';
      });
    } catch (_) {
      // Ignorar si no hay conexión; se mantiene el perfil en caché
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    Navigator.of(context).pop(); // Cerrar bottom sheet

    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (picked != null) {
        setState(() {
          _newAvatarFile = File(picked.path);
        });

        if (mounted) {
          AppToast.show(
            context,
            message: 'Imagen seleccionada. Presiona "SAVE CHANGES" para aplicarla.',
            type: ToastType.info,
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      await SweetAlert.showError(
        context,
        title: 'Error de Selección',
        message: 'No se pudo acceder a la imagen seleccionada. Por favor, inténtalo de nuevo.',
      );
    }
  }

  void _showImagePickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Barra superior de arrastre
                Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const Text(
                  'Cambiar Foto de Perfil',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Selecciona una opción para actualizar tu foto',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),

                // Botón Cámara
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  title: const Text(
                    'Tomar Foto con la Cámara',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  subtitle: const Text(
                    'Abre la cámara para una nueva foto',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  onTap: () => _pickImage(ImageSource.camera),
                ),
                const SizedBox(height: 8),

                // Botón Galería
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.photo_library_rounded,
                      color: AppColors.accent,
                      size: 22,
                    ),
                  ),
                  title: const Text(
                    'Elegir de la Galería',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  subtitle: const Text(
                    'Selecciona una foto desde tu dispositivo',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  onTap: () => _pickImage(ImageSource.gallery),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleSaveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      // 1. Guardar cambios de texto (nombre y teléfono)
      final updatedProfile = await ApiService.updateProfile(
        nombre: _nameController.text,
        telefono: _phoneController.text.isNotEmpty ? _phoneController.text : null,
      );

      // 2. Si se eligió una nueva imagen, subirla a Supabase Storage vía backend
      UserSession finalProfile = updatedProfile;
      if (_newAvatarFile != null) {
        finalProfile = await ApiService.uploadProfileImage(_newAvatarFile!);
      }

      if (!mounted) return;
      setState(() {
        _profile = finalProfile;
        _newAvatarFile = null;
        _isSaving = false;
      });

      AppToast.show(
        context,
        message: '¡Perfil actualizado exitosamente!',
        type: ToastType.success,
      );
    } on BadRequestException catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      await SweetAlert.showWarning(
        context,
        title: 'Verifica los Datos',
        message: e.message,
        confirmBtnText: 'Revisar',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      if (e.statusCode == 400) {
        await SweetAlert.showWarning(
          context,
          title: 'Datos Inválidos',
          message: ApiService.friendlyBadRequestMessage(
            e.message,
            defaultMsg: 'Verifica que el nombre y teléfono tengan un formato adecuado.',
          ),
          confirmBtnText: 'Revisar',
        );
      } else {
        await SweetAlert.showError(
          context,
          title: 'Error al Guardar',
          message: e.message,
          confirmBtnText: 'Entendido',
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      await SweetAlert.showError(
        context,
        title: 'Error Inesperado',
        message: e.toString(),
        confirmBtnText: 'Aceptar',
      );
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await SweetAlert.showConfirm(
      context,
      title: '¿Cerrar Sesión?',
      message: 'Tendrás que volver a ingresar tus credenciales para escanear boletos.',
      confirmBtnText: 'Cerrar Sesión',
      cancelBtnText: 'Cancelar',
      confirmBtnColor: AppColors.error,
    );

    if (confirm == true) {
      await ApiService.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayRole = (_profile?.rolNombre.isNotEmpty == true
            ? _profile!.rolNombre
            : widget.userRole ?? 'OPERADOR')
        .toUpperCase()
        .replaceAll('ROLE_', '')
        .trim();

    final isRepresentante = displayRole == 'REPRESENTANTE';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: widget.onBackToScanner != null
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                onPressed: widget.onBackToScanner,
              )
            : null,
        centerTitle: true,
        title: const Text(
          'Edit Profile',
          style: TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Cerrar Sesión',
            icon: const Icon(
              Icons.logout_rounded,
              color: AppColors.textSecondary,
              size: 22,
            ),
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),

                // Avatar de Perfil con borde circular y botón flotante de lápiz (idéntico a la imagen)
                Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Anillo contenedor del avatar
                      Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surfaceCard,
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.65),
                            width: 2.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.22),
                              blurRadius: 18,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: _buildAvatarImage(),
                        ),
                      ),

                      // Badge circular ámbar con icono de lápiz para editar foto
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _showImagePickerSheet,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.background,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.edit_rounded,
                              color: Colors.black,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Subtexto indicador para cambiar foto
                Center(
                  child: TextButton.icon(
                    onPressed: _showImagePickerSheet,
                    icon: const Icon(
                      Icons.camera_alt_outlined,
                      size: 15,
                      color: AppColors.primary,
                    ),
                    label: const Text(
                      'Cambiar foto de perfil',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Campo 1: Full Name / Nombre Completo
                _buildFieldLabel('Full Name'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _buildInputDecoration(
                    hintText: 'Tu nombre completo',
                    prefixIcon: Icons.person_outline_rounded,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor ingresa tu nombre completo';
                    }
                    if (value.trim().length < 3) {
                      return 'El nombre debe tener al menos 3 caracteres';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                // Campo 2: Email (Solo Lectura)
                _buildFieldLabel('Email Address'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _emailController,
                  readOnly: true,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _buildInputDecoration(
                    hintText: 'correo@eventhive.com',
                    prefixIcon: Icons.alternate_email_rounded,
                    suffixIcon: Icons.lock_outline_rounded,
                  ),
                ),
                const SizedBox(height: 18),

                // Campo 3: Phone Number / Teléfono
                _buildFieldLabel('Phone Number'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _buildInputDecoration(
                    hintText: '+57 300 123 4567',
                    prefixIcon: Icons.phone_outlined,
                  ),
                  validator: (value) {
                    if (value != null && value.trim().isNotEmpty) {
                      final clean = value.replaceAll(RegExp(r'[\s\-\+\(\)]'), '');
                      if (clean.length < 7 || int.tryParse(clean) == null) {
                        return 'Por favor ingresa un número de teléfono válido';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                // Campo 4: Rol Asignado (Representante u Operador)
                _buildFieldLabel('Assigned Role'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isRepresentante
                            ? Icons.military_tech_rounded
                            : Icons.verified_user_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayRole,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                              ),
                            ),
                            Text(
                              isRepresentante
                                  ? 'Acceso total de administración y check-in'
                                  : 'Operador autorizado para validación de accesos',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Text(
                          'ACTIVO',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Campo 5: Organización (si aplica)
                if (_profile?.organizacionNombre != null &&
                    _profile!.organizacionNombre!.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _buildFieldLabel('Organization'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.business_rounded,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _profile!.organizacionNombre!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 36),

                // Botón SAVE CHANGES idéntico a la imagen (botón oscuro redondeado de ancho completo)
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _handleSaveChanges,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E2430),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF1E2430).withValues(alpha: 0.6),
                      elevation: 3,
                      side: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        width: 1.2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation(AppColors.primary),
                            ),
                          )
                        : const Text(
                            'SAVE CHANGES',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        letterSpacing: 0.1,
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    IconData? prefixIcon,
    IconData? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: AppColors.primary, size: 20)
          : null,
      suffixIcon: suffixIcon != null
          ? Icon(suffixIcon, color: AppColors.textSecondary, size: 19)
          : null,
      filled: true,
      fillColor: AppColors.surfaceCard,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error),
      ),
    );
  }

  Widget _buildAvatarImage() {
    // 1. Si seleccionó un archivo local
    if (_newAvatarFile != null) {
      return Image.file(
        _newAvatarFile!,
        fit: BoxFit.cover,
        width: 104,
        height: 104,
      );
    }

    // 2. Si tiene URL en perfil remoto
    final avatarUrl = _profile?.displayAvatarUrl ?? '';
    if (avatarUrl.isNotEmpty) {
      return Image.network(
        avatarUrl,
        fit: BoxFit.cover,
        width: 104,
        height: 104,
        errorBuilder: (context, error, stackTrace) => _buildAvatarFallback(),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
          );
        },
      );
    }

    // 3. Fallback inicial con iniciales o icono
    return _buildAvatarFallback();
  }

  Widget _buildAvatarFallback() {
    final name = _nameController.text.trim();
    if (name.isNotEmpty) {
      final initial = name.substring(0, 1).toUpperCase();
      return Container(
        color: AppColors.surfaceElevated,
        alignment: Alignment.center,
        child: Text(
          initial,
          style: const TextStyle(
            fontSize: 38,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      );
    }

    return Container(
      color: AppColors.surfaceElevated,
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_rounded,
        size: 50,
        color: AppColors.primary,
      ),
    );
  }
}
