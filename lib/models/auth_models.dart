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
  final String? organizacionNombre;

  UserSession({
    required this.id,
    required this.nombre,
    required this.correo,
    this.telefono,
    this.imagenPerfil,
    this.urlImagenPerfil,
    required this.rolNombre,
    this.organizacionNombre,
  });

  String get displayAvatarUrl =>
      (urlImagenPerfil != null && urlImagenPerfil!.trim().isNotEmpty)
          ? urlImagenPerfil!.trim()
          : (imagenPerfil != null && imagenPerfil!.trim().isNotEmpty)
              ? imagenPerfil!.trim()
              : '';

  factory UserSession.fromJson(Map<String, dynamic> json) {
    String? org;
    if (json['organizacion'] is Map) {
      org = json['organizacion']['razonSocial']?.toString() ??
          json['organizacion']['nombre']?.toString();
    } else if (json['organizacion'] != null) {
      org = json['organizacion'].toString();
    }

    return UserSession(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      nombre: json['nombre']?.toString() ?? '',
      correo: json['correo']?.toString() ?? '',
      telefono: json['telefono']?.toString(),
      imagenPerfil: json['imagenPerfil']?.toString() ?? json['foto']?.toString(),
      urlImagenPerfil: json['urlImagenPerfil']?.toString() ?? json['urlFoto']?.toString(),
      rolNombre: json['rolNombre']?.toString() ?? json['rol']?.toString() ?? '',
      organizacionNombre: org,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'correo': correo,
        'telefono': telefono,
        'imagenPerfil': imagenPerfil,
        'urlImagenPerfil': urlImagenPerfil,
        'rolNombre': rolNombre,
        'organizacionNombre': organizacionNombre,
      };

  UserSession copyWith({
    int? id,
    String? nombre,
    String? correo,
    String? telefono,
    String? imagenPerfil,
    String? urlImagenPerfil,
    String? rolNombre,
    String? organizacionNombre,
  }) {
    return UserSession(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      correo: correo ?? this.correo,
      telefono: telefono ?? this.telefono,
      imagenPerfil: imagenPerfil ?? this.imagenPerfil,
      urlImagenPerfil: urlImagenPerfil ?? this.urlImagenPerfil,
      rolNombre: rolNombre ?? this.rolNombre,
      organizacionNombre: organizacionNombre ?? this.organizacionNombre,
    );
  }
}
