# EventhivePASS 🎟️

Aplicación móvil oficial de **EventHive** para el control de accesos, validación de boletos y registro de check-in en tiempo real mediante escaneo de códigos QR.

---

## 🚀 Características Principales

1. **Autenticación con EventHive Backend**:
   - Inicio de sesión para roles autorizados (**OPERADOR** y **REPRESENTANTE**).
   - Manejo de sesión seguro y persistente con tokens JWT (`Bearer`).
   - Sincronización del perfil de usuario y cierre de sesión seguro.

2. **Escáner QR en Tiempo Real**:
   - Integración con cámara de alta velocidad mediante `mobile_scanner`.
   - Control de linterna (Flash) para entornos con poca iluminación (conciertos, festivales, auditorios).
   - Cambio de cámara (frontal / trasera).
   - Mira de enfoque animada con marcadores dorados y línea láser de escaneo.
   - Prevención de lecturas duplicadas en ráfaga.

3. **Validación y Check-in de Boletos**:
   - Integración directa con el endpoint:
     `POST /api/boletos/checkin/{codigoQR}`
   - Marca automáticamente el boleto como utilizado en el backend.
   - Soporte para ingreso manual de códigos alfanuméricos en caso de boletos físicos dañados o pantallas con reflejos.

4. **Alertas Modales y Notificaciones Interactivas**:
   - **Acceso Permitido / Tiquete Válido**: Modal visual con feedback háptico, badge verde, detalles del boleto y timestamp.
   - **Boleto Ya Registrado**: Alerta ámbar de advertencia si el tiquete ya fue validado previamente.
   - **Acceso Denegado**: Alerta roja indicando la causa (código inexistente, evento equivocado o sin autorización).
   - **Toasts Flotantes**: Mensajes ligeros para acciones secundarias (linterna, reconexión, alertas).

5. **Métricas e Historial de la Sesión**:
   - Conteo en vivo de boletos válidos y rechazados.
   - Hoja deslizante (*Bottom Sheet*) con el historial de los últimos boletos escaneados en el turno.

---

## 🛠️ Tecnologías

- **Framework**: [Flutter](https://flutter.dev) (v3.47+) & [Dart](https://dart.dev) (v3.13+)
- **Scanner**: `mobile_scanner`
- **Networking**: `http` con decodificación UTF-8 y control de timeouts
- **Persistencia**: `shared_preferences`
- **Fecha y Hora**: `intl`
- **Aesthetic**: Diseño oscuro moderno con acentos ámbar/dorados inspirados en la identidad visual de EventHive.

---

## 🌐 Conexión Backend

- **Base URL**: `https://eventhive-backend-p903.onrender.com`
- **Login**: `POST /api/auth/login`
- **Check-in**: `POST /api/boletos/checkin/{codigoQR}`
- **Sesión actual**: `GET /api/auth/me`
- **Logout**: `POST /api/auth/logout`

---

## 📱 Instalación y Ejecución

```bash
# Obtener dependencias
flutter pub get

# Ejecutar en emulador o dispositivo conectado
flutter run

# Compilar APK para Android
flutter build apk --release
```
