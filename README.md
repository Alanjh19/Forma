# Forma

Aplicación móvil Flutter para planear rutinas, registrar series manualmente o con cámara y consultar el progreso en un calendario. La interfaz está en español y el entrenamiento y el historial se guardan localmente.

## Estado de los requisitos

### Aplicación

- [x] Nueve vistas principales: Inicio, Rutinas, Reloj, Calendario, Biblioteca, Detalle del ejercicio, Sesión, Perfil e Historial.
- [x] Navegación por pestañas, hojas y rutas.
- [x] Diseño adaptable; listas desplazables, anchos máximos y pruebas con distintos tamaños de pantalla.
- [x] Dashboard, fichas ilustradas, formularios validados, búsqueda, filtros, favoritos, gestos, cámara y controles de temporizador.
- [x] Persistencia local con `shared_preferences` y catálogo de ejercicios disponible sin conexión después de descargar sus recursos.
- [x] Paquetes externos: `camera`, `google_mlkit_pose_detection`, `shared_preferences`, `flutter_animate`, `wakelock_plus` y `file_picker`.
- [x] Icono personalizado y splash oscuro de Forma.

### Git y GitHub

- [x] Código, pruebas, herramientas de catálogo y documentación versionados con Git.
- [x] README, carpetas por función y `.gitignore`.
- [x] Repositorio publicado en GitHub; mantener commits pequeños y descriptivos en los siguientes cambios.

### Distribución

- [x] Nombre: Forma. Identificador Android: `mx.entrena.forma`.
- [x] Versión y `versionCode` configurados en `pubspec.yaml`.
- [x] Icono Android y splash configurados.
- [x] Keystore de publicación generado localmente y configuración de firma release preparada. El keystore y sus contraseñas se guardan fuera del repositorio.
- [ ] APK release firmado y Android App Bundle firmado.

### Material de publicación y evidencia

- [ ] PDF con descripción, público, recursos gráficos, versión, paquetes y explicación de permisos.
- [ ] Icono de tienda de 512 × 512 px, banner promocional y cinco capturas.
- [ ] Video de evidencia de 3 a 5 minutos que muestre instalación, flujo, validaciones, cámara, persistencia y código.

## Requisitos

- Flutter y Dart según `pubspec.yaml`.
- Android SDK y Java 17 para compilar Android en este entorno.
- Python 3 para obtener el catálogo ilustrado.

## Preparar, ejecutar y probar

El catálogo usa [Exercise Images de Marvin Nazari](https://github.com/MarvinNazari/exercise-images), con licencia CC0 1.0. `tool/catalog.py` descarga una revisión fija del repositorio y crea `assets/exercises/`; estos archivos generados se excluyen de Git para no duplicar el paquete fuente. La primera preparación requiere Internet.

```bash
python3 tool/catalog.py
flutter pub get
flutter analyze
flutter test
```

Con un emulador Android ya iniciado:

```bash
bash tool/run_android.sh
```

El script usa Java 17 por defecto; se puede indicar otra ruta mediante `FORMA_JDK`.

## Compilación Android

```bash
flutter build apk --release
flutter build appbundle --release
```

La firma release usa `android/key.properties`, un archivo local que no debe versionarse. El keystore se guarda fuera del repositorio; `.gitignore` excluye `*.jks`, `*.keystore` y `key.properties`. Si falta la configuración local, la compilación release no debe distribuirse hasta restaurar las credenciales.

## Permisos Android

| Permiso | Uso |
| --- | --- |
| `CAMERA` | Mostrar la cámara durante una serie y estimar postura/repeticiones en el dispositivo. |
| `INTERNET` | Descargar el catálogo ilustrado al preparar el proyecto y permitir la actividad de conexión de plugins. El entrenamiento y el historial no requieren cuenta ni servidor. |
| `ACCESS_NETWORK_STATE` | Lo añade un plugin Android para consultar conectividad. |
| `WAKE_LOCK` | Mantener activa la pantalla durante una serie guiada. |
| `RECEIVE_BOOT_COMPLETED`, `FOREGROUND_SERVICE` | Los incorpora el plugin de wakelock según el manifiesto fusionado; verificar la necesidad en el APK release antes de publicar. |
| `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` (hasta API 28) | Compatibilidad de selección de archivos en versiones antiguas de Android. |
| `RECORD_AUDIO` | Lo declara el plugin de cámara; la app no graba audio. Revisar si puede retirarse en el manifiesto fusionado de publicación. |

El archivo de respaldo se elige con el selector de documentos del sistema. La app no solicita acceso amplio al almacenamiento.
