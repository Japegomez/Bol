# Trabajo pendiente

Última actualización: 2026-12-13. Origen: auditoría de seguridad (PR #126), triage de Dependabot y review PR #131.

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

## Dependencias
- **Migrar `package:flutter/material.dart` a `material_ui`** (84 archivos; Flutter 3.50 lo depreca y `flutter analyze --fatal-infos` falla). Después, subir Flutter y quitar el pin `flutter-version: 3.44.4` de `.github/workflows/ci.yml`.
- **Grupo `pub-minor-patch` (PR #125, cerrada):** depende de lo anterior. Exige Dart 3.13 (`web` ≥ 1.1.2, `build_runner` ≥ 2.17, `analyzer` ≥ 14.6). Además `flutter_local_notifications` 18 → 23 rompe `cooking_notification_service.dart` (8 errores de API) y hay que adaptarlo.
- **`flutter_riverpod` 3.x (PR #114, cerrada con ignore de versión mayor):** se mergeó en #108 y se revirtió en `b4a8ae9` por incompatible. Migrar a Riverpod 3 es una tarea aparte.
