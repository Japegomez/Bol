# Trabajo pendiente

Última actualización: 2026-12-15. Origen: auditoría de seguridad (PR #126), triage de Dependabot y reviews de los PR #131 y #141.

## Seguridad: hallazgos sin arreglar

### Problema de código, no abordado
- **C5 – la moderación de imágenes no se aplica al subir.** El cliente sube directo a Storage y llama a la moderación después, así que se puede saltar usando la API. Arreglo: bucket de cuarentena, moderación en una Edge Function que mueve el archivo al bucket final, y cerrar la escritura directa.

### No se puede arreglar desde el repositorio
- **`import_google_avatar` y `profiles.avatar_source`** existen solo en el proyecto desplegado, no en ninguna migración. Revisarlos en el proyecto real o traerlos al repo.
- **Ajustes de despliegue (Supabase):** captcha de GoTrue (`[auth.captcha]`), revocación de sesiones en el servidor al cambiar la contraseña y límites de PostgREST.

### Decisiones de alcance
- **Objetos antiguos de `share-og`:** el listado está cerrado, pero los objetos existentes no se purgan.
- **Límites de longitud** de textos en recetas y perfiles, y número de objetos por usuario en Storage: sin añadir (endurecimiento sin impacto demostrado; un límite mal elegido podría romper datos existentes).

## Seguridad: acciones al desplegar el PR #126
- [ ] Aplicar la migración `053_security_audit_fixes.sql` al proyecto real.
- [ ] Limpiar datos antiguos y ejecutar `VALIDATE CONSTRAINT` en las restricciones `NOT VALID`: `recipes_photo_url_not_absolute`, `profiles_avatar_url_allowed_host`, `user_feedback_message_max_length`.
- [x] Desplegar las Edge Functions que usan `_shared/ai_quota.ts` (`recipe-assistant`, `moderate-image`, `translate-recipe`, `translate-titles`) — hecho 13/12/2026 (parches PR #131: cuota tras validar, IP sin `x-real-ip`, fallback LLM).

## Validar en dispositivo antes de promocionar la próxima versión
- [ ] **Actualización de `flutter_secure_storage` 9 → 10 en Android (PR #136).** Guarda la sesión y la clave de la base de datos local. Cuando la v9 guardó ambas en el mismo fichero, la v10 migra la sesión pero no la clave; `DatabaseKey` la recupera con `LegacyDatabaseKey.kt` y, si no puede leerla en ese momento, no crea otra ni borra la base. Comprobado en un emulador (API 34) con una app de prueba; falta la app real.
  - Prueba: con la versión publicada y la sesión iniciada, hacer un cambio en modo avión, actualizar desde la pista interna sin desinstalar y sin abrir antes la app; comprobar la sesión, los datos y el cambio pendiente.
  - `LegacyDatabaseKey.kt` usa clases internas del plugin: al actualizarlo, comprobar que siguen existiendo. Se puede borrar cuando ya nadie actualice desde la v1.5.0 o anterior.
  - `drift` 2.36 (PR #145) va en la misma versión: si falla la base de datos local, revisar ambos.

## Dependencias
- **Migrar `package:flutter/material.dart` a `material_ui`** (84 archivos; Flutter 3.50 lo depreca y `flutter analyze --fatal-infos` falla). Después, subir Flutter y quitar el pin `flutter-version: 3.44.4` de `.github/workflows/ci.yml` y `codemagic.yaml`, y las reglas `ignore` de `.github/dependabot.yml` que dependen de él.
- **`upgrader` 14 (PR #144, cerrada):** depende de lo anterior. Usa `material_ui`/`cupertino_ui`, y con el `MaterialApp` de `package:flutter/material.dart` el aviso de nueva versión falla con «No MaterialLocalizations found». El CI no lo detecta. No tiene regla `ignore`: si Dependabot la vuelve a proponer, cerrarla.
- **Grupo `pub-minor-patch` (PR #125, cerrada):** depende de lo anterior. Exige Dart 3.13 (`web` ≥ 1.1.2, `build_runner` ≥ 2.17, `analyzer` ≥ 14.6). Además `flutter_local_notifications` 18 → 23 rompe `cooking_notification_service.dart` (8 errores de API) y hay que adaptarlo.
- **`flutter_riverpod` 3.x (PR #114, cerrada con ignore de versión mayor):** se mergeó en #108 y se revirtió en `b4a8ae9` por incompatible. Migrar a Riverpod 3 es una tarea aparte.
