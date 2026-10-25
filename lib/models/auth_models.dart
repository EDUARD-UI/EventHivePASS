class LoginRequest {
  final String correo;
  final String clave;

  LoginRequest({required this.correo, required this.clave});

  Map<String, dynamic> toJson() => {
        'correo': correo.trim(),
        'clave': clave,
      };
}

class LoginResponseData {
  final int id;
  final String accessToken;
  final String refreshToken;
  final String tipo;
  final String correo;
  final String rol;

  LoginResponseData({
    required this.id,
    required this.accessToken,
    required this.refreshToken,
    required this.tipo,
    required this.correo,
    required this.rol,
  });

  factory LoginResponseData.fromJson(Map<String, dynamic> json) {
    return LoginResponseData(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      accessToken: json['accessToken'] ?? '',
      refreshToken: json['refreshToken'] ?? '',
      tipo: json['tipo'] ?? 'Bearer',
      correo: json['correo'] ?? '',
      rol: json['rol'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'tipo': tipo,
        'correo': correo,
        'rol': rol,
      };
}

class UserSession {
  final int id;
  final String nombre;
  final String correo;
  final String? telefono;
  final String? imagenPerfil;
  final String? urlImagenPerfil;
  final String rolNombre;

  UserSession({
    required this.id,
    required this.nombre,
    required this.correo,
    this.telefono,
    this.imagenPerfil,
    this.urlImagenPerfil,
    required this.rolNombre,
  });

  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      nombre: json['nombre'] ?? '',
      correo: json['correo'] ?? '',
      telefono: json['telefono'],
      imagenPerfil: json['imagenPerfil'],
      urlImagenPerfil: json['urlImagenPerfil'],
      rolNombre: json['rolNombre'] ?? '',
    );
  }
}
