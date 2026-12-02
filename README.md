# Mi Academia Musical 🎵

Aplicación móvil Android desarrollada en **Flutter** (100% offline-first con **SQLite** y formato en pesos colombianos **COP**) para administrar academias de música y clases particulares de profesores independientes.

## Funciones Principales
- **Panel de Inicio y Alertas del Día**: Resumen de estudiantes al día, con abono parcial o pendientes, saldo total por cobrar y agenda de clases del día.
- **Gestión de Alumnos, Paquetes y Clases Sueltas**: Control de instrumento, clases vistas vs. restantes, abonos parciales, bitácora pedagógica (tema visto y tarea) y ficha completa del estudiante.
- **Recordatorios por WhatsApp (+57)**: Plantillas listas para enviar cobros, resúmenes de clase/tarea y avisos de renovación de mensualidad con instrucciones de pago (Nequi / Daviplata / Bancolombia).
- **Agenda Semanal y Profesores**: Horarios por día/salón, control de asistencia (*Vista*, *Cancelada sin aviso*, *Cancelada con aviso*, *Reprogramada*) y liquidación automática por clase dictada para profesores externos.
- **Finanzas Separadas y Copias de Seguridad**: Balance independiente entre *Mi Academia* y *Clases Particulares*, registro de gastos y respaldo/restauración local en JSON.
- **Actualizaciones Remotas OTA (Shorebird)**: Descarga e instala parches de mejoras y nuevas funciones directamente sin reinstalar el APK.

## Arquitectura
- `lib/domain/`: Modelos de negocio (`models.dart`) y plantillas de WhatsApp (`whatsapp_template_service.dart`).
- `lib/data/`: Persistencia SQLite (`database_service.dart`), repositorio transaccional (`music_academy_repository.dart`) y servicio OTA (`update_service.dart`).
- `lib/ui/`: `AppViewModel`, `UpdateViewModel`, tema Material 3, modales y pantallas por módulo (`dashboard`, `students`, `schedule`, `teachers`, `finance`, `onboarding`).

## Desarrollo y Actualizaciones con Shorebird
- Verificar estado: `shorebird doctor`
- Generar release inicial APK: `shorebird release android --artifact=apk`
- Publicar actualización remota OTA (código Dart/UI): `shorebird patch android`
- Ejecutar pruebas: `flutter test`
