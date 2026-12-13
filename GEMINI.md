# Contexto de la Conversación - Kardex App (service_manager_front)

Este archivo registra el contexto de las interacciones y el estado del desarrollo de la aplicación `service_manager_front`.

## Estado del Proyecto

- **Módulos Existentes**:
  - `servin` (Vista, Cubits, Diálogos e Integración listos)
  - `user` (Modelos, Data Source, Repository, Cubits, Vista y Diálogos completamente implementados)
  - `auth` (Data Source, Repository y Cubit con soporte exclusivo para login de usuario e integración listos)
  - `login` (Vista premium de Login terminada e integrada como pantalla de inicio en `main.dart`)

## Sesión: 6 de Junio de 2026

### Tareas
1. **Revisión del módulo `user`**: Evaluación del estado de Cubits, Repository, Data Source y Modelos. Todo alineado a `AGENTS.md`.
2. **Implementación de la Vista y Diálogos de `user`**: Creación de la UI y los flujos de creación, edición y visualización detallada del usuario, siguiendo el patrón de `servin`.
3. **Implementación del Módulo `auth`**:
   - Creación de `AuthsDataSource` y `AuthsRepository` consumiendo el endpoint `POST /auths/login`.
   - Limpieza del scaffolding genérico de Auth (eliminación de `read_auths_cubit.dart` y `read_auths_state.dart`).
   - Implementación de `AuthCubit` y `AuthState` enfocados únicamente en el flujo de inicio de sesión de usuarios.
   - Reutilización de la dependencia del modelo `UserInDb` existente en `users.dart` dentro del repositorio de Auth.
4. **Implementación de la Vista de `login`**:
   - Generación del scaffolding de vista de login usando `onion dart-view login`.
   - Creación de una UI premium con gradientes, tarjeta de login, campos de entrada estilizados, toggle de visibilidad de contraseña e indicador de progreso asíncrono.
   - Modificación de `main.dart` para establecer `LoginsScreen` como pantalla inicial de la aplicación.

### Detalles de la Implementación
1.  **Modelos (`lib/src/domain/models/users.dart`)**:
    - Sigue el patrón definido en `AGENTS.md`. Posee `BaseUser`, `CreateUser`, `UpdateUser` y `UserInDb`.
    - Implementa correctamente la serialización `fromJson` y `toJson`.
2.  **DataSource (`lib/src/data/users_data_source.dart` y `auths_data_source.dart`)**:
    - `UsersDataSource`: Singleton, usa endpoint `/users`.
    - `AuthsDataSource`: Singleton, usa endpoint `/auths/login`.
3.  **Repository (`lib/src/domain/repository/users_repository.dart` y `auths_repository.dart`)**:
    - `UsersRepository`: Aplica `ReactiveRepository<UserInDb>`. Notifica mutaciones.
    - `AuthsRepository`: Consume `AuthsDataSource`, importa `UserInDb` para deserializar la respuesta del login y retorna una estructura ligera `LoginResult` (con `user`, `accessToken`, `refreshToken`).
4.  **Cubits (`lib/src/modules/user/cubit/` y `lib/src/cubits/auth_cubit/`)**:
    - `ReadUserCubit` y `WriteUserCubit`: Manejan lectura reactiva y mutaciones.
    - `AuthCubit`: Expone `login(username, password)` y despacha los estados `AuthInitial`, `AuthLoading`, `AuthSuccess` y `AuthError`.
5.  **Registro de Componentes**:
    - Registrados en los barrels `data.dart` y `repository.dart`.
    - Registrados en `lib/provider_container.dart`.
6.  **Vistas y Diálogos**:
    - **`users_view.dart`**: Implementa la lista de usuarios.
    - **`dialogs/user_editor_dialog.dart`**: Edición y creación de usuario.
    - **`dialogs/user_viewer_dialog.dart`**: Visor de detalles del usuario y eliminación interactiva reactiva.
    - **`logins_view.dart`**: Vista premium de inicio de sesión con soporte de carga e integración a `AuthCubit`. Navega a `ServinScreen` en login exitoso.

## Sesión: 13 de Diciembre de 2026

### Tareas
1. **TOTP en el detalle de Servin**: Se añadió una tarjeta en `ServinViewerScreen` que emula el comportamiento de Google Authenticator, generando localmente el código de 6 dígitos a partir de `servin.apiKey` (el mismo secreto que valida `pyotp` en el backend) y mostrando el tiempo restante de la ventana de 30 segundos.
2. **QR para Google Authenticator**: Se añadió un botón QR en la tarjeta TOTP que abre un diálogo con el URI `otpauth://` del Servin (emisor = tipo de Servin) y permite compartirlo como imagen PNG.

### Detalles de la Implementación
1.  **Dependencias (`pubspec.yaml`)**:
    - Se agregó `auth_totp: ^2.0.0` (SHA1, 6 dígitos sin padding: compatible con `pyotp.TOTP`).
    - Se declaró `qr: ^3.0.3` como dependencia directa (ya venía como transitiva de `auth_totp`) para generar el QR offline.
2.  **Utilidad (`lib/src/tools/totp_tool.dart`)**:
    - `TotpTool.generate()` normaliza el secreto (mayúsculas, sin espacios ni guiones), valida Base32 (`^[A-Z2-7]{16,}$`) y usa `AuthTOTP.generateHOTPCode` con `counter = unixSeconds ~/ 30` para poder inyectar la fecha en pruebas.
    - `TotpTool.secondsRemaining()` calcula la ventana local y `TotpTool.formatCode()` agrupa el código en `123 456`.
    - `TotpTool.buildOtpAuthUri()` arma `otpauth://totp/{tipo}:{nickname}?secret=...&issuer={tipo}&algorithm=SHA1&digits=6&period=30` y devuelve `null` si el secreto no es Base32 válido.
    - `TotpTool.buildQrImage()` genera la matriz con `QrCode.fromData` (corrección de errores M) sin usar servicios externos.
3.  **Widget (`lib/src/modules/servin/view/widgets/servin_totp_card.dart`)**:
    - `StatefulWidget` con un `Timer` de un segundo alineado al reloj (se reprograma al cruzar cada segundo, sin deriva) y cancelado en `dispose`; barra de progreso `restante / 30` con colores verde/ámbar/rojo, cuenta atrás y botón para copiar el código. El código cambia exactamente al cruzar la ventana Unix de 30 s, igual que Google Authenticator.
    - Recibe `nickname` y `type`; el botón QR abre el diálogo solo si el secreto es válido.
4.  **Integración (`servin_viewer_dialog.dart`)**:
    - La tarjeta se muestra debajo de la fila "Api Key", reutilizando `servin.apiKey`, `servin.nickname` y `servin.type`.
5.  **Emisor por tipo (`servin_type_visuals.dart`)**:
    - `ServinType.displayName` devuelve `Neptuno`, `Mercury`, `Serum` o `Cometabox`.
6.  **Render del QR (`lib/src/modules/servin/view/widgets/qr_matrix_view.dart`)**:
    - `CustomPaint` que dibuja la matriz en blanco y negro con zona de silencio de 4 módulos.
7.  **Diálogo (`lib/src/modules/servin/view/dialogs/totp_qr_dialog.dart`)**:
    - QR de 220 px con etiqueta `{tipo} · {nickname}`, instrucciones para Google Authenticator, aviso de seguridad y botón "Compartir imagen" que captura el `RepaintBoundary` a PNG (pixel ratio 3.0) y lo comparte con `SharePlus`.
8.  **Pruebas**:
    - `test/totp_tool_test.dart`: vectores RFC 6238, estabilidad y cambio de ventana, normalización, secretos inválidos, `secondsRemaining`, URI `otpauth://` (incluida la codificación de espacios) y generación de la matriz QR.
    - `test/servin_and_telegram_bot_models_test.dart`: `ServinType.displayName`.
    - `test/servin_totp_qr_dialog_test.dart`: render del diálogo con QR, etiqueta y botón de compartir; estado de secreto inválido.
9.  **Verificación**:
    - `flutter analyze`: sin problemas.
    - `flutter test`: 23 pruebas aprobadas.
