# Tareas - MealPlanner

> Actualizado: 15/12/2026 — PR #141: página de enlaces compartidos en Cloudflare con vista previa, fix de login, dependencias (`flutter_secure_storage` 10, `drift` 2.36) + docs
> Metodología: Kanban personal. Actualizar al inicio y al final de cada sesión de trabajo.

---

## Estado del proyecto

| Fase                    | Estado     | Descripción                                                                   |
| ----------------------- | ---------- | ----------------------------------------------------------------------------- |
| Fase 1 — Setup          | Completada | Flutter, Supabase, OAuth, CI/CD Codemagic, builds Android + iOS verificados  |
| Fase 2 — Auth y perfiles| Completada | F1 auth, F2 perfil y F3 hogar en UI; modo individual en planificador y lista |
| Fase 3 — Recetario      | Completada | CRUD + asistente IA (crear/editar/adaptar, nutrición, etiquetas); F4–F5        |
| Fase 4 — Planificador   | Completada | Vista semanal vertical, slots, drag-and-drop, sobras, texto libre, Realtime |
| Fase 5 — Lista compra   | Completada | Vista agrupada, CRUD, sync planificador↔lista por `plan_slot_id`, exportación, Realtime hogar |
| Fase 6 — Red social     | Completada | Recetas públicas, exploración, valoraciones, seguimiento, feed, perfiles públicos; **compartir por enlace** (privado token / público id) |
| Fase 7 — Acceso offline | Completada | Caché local Drift en iOS/Android; edición offline en modo individual; hogar solo lectura; sync al reconectar; **sin soporte offline en web** |
| Fase 8 — Modo cocina   | Completada | Código, perfil extensión iOS en Codemagic y validación manual en dispositivo |

---

## Compartir recetas por enlace (RF-SOC-08)

- [x] Spec + plan: `docs/superpowers/specs/2026-07-21-recipe-whatsapp-share-links-design.md`, `docs/superpowers/plans/2026-07-21-recipe-whatsapp-share-links-plan.md`
- [x] Migración `025_recipe_share_links.sql` (tabla, RLS lectura con enlace activo, RPCs `get_or_create_recipe_share_link` / `resolve_recipe_share`) aplicada en remoto
- [x] Firebase Hosting en `mealplanner-a818e.web.app` (landing + `.well-known` AASA / assetlinks; SHA-256 = Play **app signing**)
  - Redirige la landing al Worker de Cloudflare; paths AASA `/r/*`, `/p/*`, `/h/*`
- [x] UI compartir en ficha propia y detalle público (Explore); `share_plus` (enlace + texto; **sin** adjuntar foto)
- [x] Deep links (`app_links`) + pending link tras login; Android App Links + iOS Associated Domains
  - `go_router`: mapeo de URLs Hosting `/p/<id>` → `/home/explore/:id`, `/r/<token>` → `/share/r/:token`, `/h/<code>` → join con `?code=` (también URI completa HTTPS y Supabase landing); `onException` de respaldo
  - Pending link en `FlutterSecureStorage` (migración desde SharedPreferences); `GoRouter` estable entre refresh de token
  - Resolver privado `SharePrivateLinkScreen`; detalle vía `get_shared_recipe` (token en `extra`, no query); no cachear fichas ajenas en Drift
  - URLs de share vía Firebase Hosting; mensaje WhatsApp con URL + título
  - Tests: `test/share_urls_test.dart`
- [x] Fork desde receta compartida / hogar / pública vía `fork_recipe_into_my_book` (`026`; token obligatorio en enlace privado, `039`)
- [x] Remediación seguridad share/hogar (`037`–`043`) **aplicada en remoto** (13/08/2026): token-gate lecturas, revoke de enlaces, rate-limit invite, ratings visibles, endurecimiento RLS/privilegios
- [x] `044_revoke_anon_execute` **aplicada en remoto**: `REVOKE EXECUTE` a `anon` en RPCs privilegiadas; helpers de RLS (`is_household_member`, `shares_household_with`, `can_access_*`, `auth_is_admin`) siguen ejecutables por `anon`
- [ ] Validar en dispositivo (prueba cerrada / TestFlight): WhatsApp → app → ficha → fork; enlace caducado / revocado

---

## Fase 1 — Setup

### Setup inicial del proyecto

- [x] Inicializar proyecto Flutter: `flutter create meal_planner`
- [x] Configurar `flutter_lints` y `analysis_options.yaml`
  - Excluye `build/**` y `.dart_tool/**` del analyzer (evita escanear artefactos de dependencias en CI)
- [x] Definir estructura de carpetas Feature-First (`lib/core/`, `lib/features/`, `lib/router/`)
- [x] Instalar dependencias base (`supabase_flutter`, `flutter_riverpod`, `go_router`)
  - También instaladas: Sentry, Firebase Analytics, logger, secure storage, connectivity, upgrader, in_app_review, google_sign_in, sign_in_with_apple
- [x] Crear repositorio en GitHub y primer commit
  - Remote `origin` → `https://github.com/Japegomez/Bol.git`
- [x] Configurar GitHub Actions básico (análisis estático + `flutter test` en cada PR)
  - Job **`quality`**: `dart format --set-exit-if-changed`, `flutter analyze --fatal-infos lib test`, `flutter test --coverage`, umbral `very_good_coverage` (excluye generated/l10n/presentation/widgets)
  - Dependabot semanal (`pub` en `/meal_planner`, `github-actions` en `/`; target `develop`)
- [x] Añadir `.env.example` y `dart_defines.example.json` (`SUPABASE_*`, `SENTRY_DSN`, `GOOGLE_*`, `TURNSTILE_SITE_KEY`)
  - Valores reales en `dart_defines.json` / `.env` local (gitignored); Codemagic como Environment Variables

### Prueba local (emulador Android)

- [x] Documentar flujo de ejecución local con `dart_defines.json`
- [x] Verificar app en emulador Android (manual)

**Preparación (una vez):**

```powershell
cd meal_planner
copy dart_defines.example.json dart_defines.json
# Editar dart_defines.json: SUPABASE_URL, SUPABASE_ANON_KEY, GOOGLE_*
flutter emulators --launch Pixel_8   # o ▶ en Android Studio → Device Manager
```

Esperar arranque completo. `flutter emulators` lista AVDs instalados; `flutter devices` solo muestra dispositivos **encendidos**:

```powershell
adb devices          # debe mostrar emulator-5554   device
flutter devices
```

**Ejecutar la app:**

```powershell
flutter run -d emulator-5554 --dart-define-from-file=dart_defines.json
```

Alternativa web (requiere **hot restart** tras cambios en providers o `index.html`):

```powershell
flutter run -d web-server --web-port=8080 --dart-define-from-file=dart_defines.json
```

Web: `web/index.html` incluye `passkeys_bundle.js` (dependencia transitiva de `supabase_flutter` / WebAuthn).

Variables: `--dart-define-from-file=dart_defines.json` → leídas por `lib/core/config/env.dart` en compile time.

### Setup Supabase

- [x] Crear proyecto en Supabase (región `eu-west-1`) — proyecto `meal_planner`, ref `hxtynisikjpwlvpdgdbt`
- [x] Crear migración `001_profiles`: tabla `profiles`, trigger `auth.users` → `profiles`
- [x] Crear migración `002_households`: tablas `households` y `household_members`
- [x] Crear migración `003_recipes`: tablas `recipes`, `ingredients`, `recipe_steps`, `nutrition_info`
- [x] Crear migración `004_planner`: tablas `weekly_plans` y `plan_slots`
- [x] Crear migración `005_shopping`: tablas `shopping_lists` y `shopping_items`
- [x] Configurar Row Level Security (RLS) en todas las tablas
  - Política: usuario solo accede a sus propios datos o a los del hogar al que pertenece
- [x] Crear índices de rendimiento (recetas por usuario, plan por semana, lista de compra activa)
- [x] Configurar Supabase Storage: bucket `recipe-photos` (privado, acceso por usuario)
- [x] Activar Supabase Realtime en `plan_slots` y `shopping_items` (para hogares compartidos)
- [x] Configurar Google Sign-In nativo en Google Cloud (3 clientes OAuth: Web, Android, iOS)
  - Web: Client ID + Secret → Supabase Auth; redirect URI de Supabase
  - Android: package `com.japegomez.meal_planner` + SHA-1 debug y release
  - iOS: bundle `com.japegomez.mealPlanner`
- [x] Configurar proveedor Google en Supabase Auth (Client ID + Secret del cliente **Web**; activar **Skip nonce check**)
- [x] Configurar proveedor OAuth Apple en Supabase Auth (Key ID + Team ID de Apple Developer)
- [x] Generar modelos Dart con **Supadart** (`meal_planner/lib/core/supabase/models/`)

### Edge Functions

- [x] Edge Function `moderate-image`: moderación de fotos con Google Cloud Vision SafeSearch
  - Invocada al elegir imagen en formulario de receta y edición de perfil
  - Secret `GOOGLE_VISION_API_KEY` en Supabase; despliegue documentado en `supabase/README.md` (PR #37)
- [x] Edge Function `recipe-assistant`: generación/adaptación de recetas y estimación nutricional (PR #47)
  - Modos: `generate_recipe`, `generate_nutrition`; JWT de usuario validado (`auth.getUser`)
  - Cuota por usuario + cooldown + tope global + tope por IP (migraciones `022`/`023`/`045`, RPC `check_and_increment_ai_usage`; secrets `AI_ASSISTANT_*`)
    - Producción (13/08/2026): **20**/usuario/día, cooldown **5 s**, global **500**/día, IP **50**/día (hash SHA-256; agotado → `service_at_capacity`)
    - Gemini solo desde Edge Function (`LLM_API_KEY`); el cliente no llama a Google AI
    - `044`: RPCs internas (`check_and_increment_ai_usage`, rebuild/merge/snapshot, OG) solo `service_role`
  - Límite de prompt **3.000 caracteres** (cliente + Edge Function); imagen opcional (jpeg/png/webp, ~1 MB cliente / ~1.5 MB servidor)
  - Multimodal: foto sola → extracción; foto + texto → ambos; dictado nativo (`speech_to_text`) rellena el prompt en cliente
  - Cliente OpenAI-compatible vía secrets `LLM_*` (recomendado Gemini `gemini-3.5-flash-lite` en proyecto GCP **sin** billing; Translation/Vision en proyecto con billing)
  - Documentado en `supabase/README.md`
- [x] Edge Function **`share-landing`**: devuelve el título y la ficha (JSON) y la foto redimensionada (`/image.jpg`) de lo compartido
  - Migraciones `032_share_og_metadata.sql` / `034_share_og_no_photo.sql` / `036_household_invite_og.sql` / `057_share_og_photo.sql` / `058_share_recipe_preview.sql` / `059_share_recipe_full_card.sql` (057–059 **aplicadas en remoto**); `verify_jwt: false`
  - El HTML lo genera el Worker de Cloudflare `cloudflare/share-worker`: Edge Functions **y Storage** en `*.supabase.co` fuerzan `text/plain` (el bucket `share-og` ya no se usa)
  - Landing **sin** botón “Abrir en Böl” (solo App Store y Google Play, bajo el título); también aplica a `/h/<code>` (invitación hogar)
  - Tests del Worker: `node --test` en `cloudflare/share-worker`; despliegue en `supabase/README.md`
  - Firebase Hosting redirige `/r/*`, `/p/*` y `/h/*` al Worker (plan Spark, sin Cloud Functions)

### Servicios externos (observabilidad y UX)

- [x] Instalar y configurar **Sentry** (`sentry_flutter`)
  - Inicializar en `main.dart` con `SentryFlutter.init`; DSN en variable de entorno `SENTRY_DSN`
  - `tracesSampleRate: 0.2` en producción; `1.0` en desarrollo
  - Añadir `SENTRY_DSN` a Codemagic Environment Variables
- [x] Integrar **Firebase Analytics** en código (`firebase_core`, `firebase_analytics`, `AnalyticsService`)
  - Init en `main.dart`; sin API keys en `--dart-define` (config vía `firebase_options.dart`)
  - Android: permiso `AD_ID` en manifiesto + `google_analytics_adid_collection_enabled` (analíticas, no anuncios); declarar **Sí → Analíticas** en Play Console
  - Quitar `posthog_flutter` y variables `POSTHOG_*`
- [x] Vincular proyecto Firebase (manual)
  - Proyecto `mealplanner-a818e`; apps Android + iOS
  - `flutterfire configure` → `lib/core/firebase/firebase_options.dart`
  - Archivos commiteados: `google-services.json`, `GoogleService-Info.plist`
  - **No** requiere grupo env `firebase` en Codemagic (van en el repo)
- [x] Configurar **`logger`** (Dart)
  - Instancia global en `lib/core/utils/logger.dart`
  - En producción: `error`/`warning` → breadcrumbs Sentry vía `SentryLogOutput`
- [x] Instalar **`flutter_secure_storage`**
  - Sesión Supabase en Keychain/Keystore: `SecureLocalStorage` + `SecureGotrueAsyncStorage` (`supabase_client.dart`)
  - Clave de la base de datos local: `DatabaseKey` (`database_key.dart`)
  - [ ] Validar en Android la actualización de la v9 a la v10 (ver `docs/pending-work.md`)
- [x] Instalar **`connectivity_plus`**
  - `connectivityProvider` (Riverpod) + banner «Sin conexión» global en `app.dart` (`ConnectivityBanner`)
- [x] Instalar **`upgrader`**
  - `UpgradeAlert` envuelve la app en `app.dart`
- [x] Instalar **`in_app_review`**
  - `ReviewPromptService` en `lib/core/review/review_prompt_service.dart`
  - Prompt semanal (cooldown 7 días) vía `WeeklyReviewPrompt` en el home cuando hay uso real (≥3 sesiones + ≥1 cambio de pestaña; no en la sesión de onboarding)
  - CTA manual «Valorar la app» en Perfil (`openStoreListing`)

### Setup CI/CD (Codemagic) ✅

> Guía de referencia: [`docs/CODEMAGIC.md`](CODEMAGIC.md)

#### Repo y pipelines

- [x] `codemagic.yaml` — workflows Android AAB + iOS IPA
- [x] Grupos declarados: `supabase`, `sentry`, `google`
- [x] `working_directory: meal_planner` (monorepo)
- [x] Firma Android en Gradle (`CM_KEYSTORE_*` + ref `meal_planner_keystore`)
- [x] Firebase commiteado (sin grupo env)
- [x] Fix `flutter analyze` en CI/CD: `lib test` + `--fatal-infos` + `flutter clean` (Android e iOS)
- [x] Merge PR [#4](https://github.com/Japegomez/Bol/pull/4) (`develop` → `main`)

#### Codemagic y consolas (manual)

- [x] Cuenta [codemagic.io](https://codemagic.io) + repo `Japegomez/meal_planner` conectado
- [x] Project path = `meal_planner`; config = `codemagic.yaml` desde raíz
- [x] Grupo `supabase`: `SUPABASE_URL`, `SUPABASE_ANON_KEY` (Secure)
- [x] Grupo `sentry`: `SENTRY_DSN` (Secure)
- [x] Grupo `google`: `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID` (Secure)
- [x] Keystore Android subido (ref `meal_planner_keystore`)
- [x] SHA-1 release del keystore → Google Cloud (cliente OAuth Android)
- [x] Apple Developer conectado en Codemagic (firma iOS)
- [x] Primer build **Android Release** en rama `main` OK
- [x] Primer build **iOS Release** en rama `main` OK
- [x] CD automático en push a `main` activo

**Opcional post-Fase-1:** protección de ramas `main` / `develop` en GitHub.

---

## Fase 2 — Autenticación y perfiles

### Migraciones de base de datos

- [x] Aplicar migraciones `001`–`005` en Supabase remoto y verificar RLS
- [x] Crear RPC `create_household(name text)` → devuelve el hogar con `invite_code` generado
  - Migración `006_household_rpcs.sql`; aplicada en remoto (27/06/2026)
- [x] Crear RPC `join_household(code text)` → valida código e inserta en `household_members`
- [x] Crear RPC `regenerate_invite_code(household_id uuid)` → solo admin del hogar
- [x] Migración `007_storage_avatars.sql`: bucket `avatars` + RLS perfiles/avatares entre miembros del hogar
  - Aplicada en remoto (27/06/2026)

### F1 - Autenticación

- [x] Instalar y configurar cliente Supabase en Flutter (`lib/core/supabase/supabase_client.dart`)
  - PKCE + `SecureLocalStorage` / `SecureGotrueAsyncStorage` (no SharedPreferences)
- [x] Pantalla de login (email + contraseña)
- [x] Pantalla de registro (email + contraseña + nombre de usuario)
  - `register_screen.dart`; aviso de confirmación por email
- [x] Pantalla de recuperación de contraseña (envío de email)
  - `forgot_password_screen.dart`
- [x] Login con Google nativo (`google_sign_in` + `signInWithIdToken` vía Supabase)
  - Google Cloud: 3 clientes OAuth (Web, Android con SHA-1, iOS)
  - Supabase: Client ID + Secret del cliente Web; **Skip nonce check** activo
  - Android: `serverClientId` = Web Client ID; cliente `GoogleSignIn` singleton en `AuthRepository`
  - iOS: `clientId` = iOS Client ID; URL scheme invertido en `Info.plist`
  - Variables: `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID` en `--dart-define` / Codemagic
  - Builds Play (closed testing / producción): SHA-1 de **App signing** en Firebase + Google Cloud; `google-services.json` con `oauth_client` no vacío (PR #33)
  - Errores `PlatformException(sign_in_failed, …: 10…)` → `AuthGoogleSignInConfigurationException` (`auth_error_mapper.dart`); guía en `docs/OAUTH_SETUP.md`
- [x] Recetario aislado por usuario: `recipesProvider` / `recipeListProvider` observan `authStateProvider` (no cachean recetas de otro usuario al cambiar sesión)
- [x] Login con Apple (Sign in with Apple; paquete `sign_in_with_apple`)
  - Configurar entitlement `com.apple.developer.applesignin` en Xcode
  - Apple Developer: App ID con Sign In with Apple activo
  - Supabase: proveedor Apple con Client ID `com.tuapp.mealplanner`
- [x] Persistencia de sesión entre cierres de la app (`supabase_flutter` + `flutter_secure_storage`)
- [x] Redirección automática: autenticado → `/home/planner`, no autenticado → `/auth/login`
  - Guard en `AppRouter` con `authStateProvider` (Riverpod)
- [x] Creación automática de perfil al registrarse por primera vez (trigger o lógica en cliente)
  - Trigger `handle_new_user` en `001_profiles.sql`
- [x] Cerrar sesión desde perfil (con confirmación modal)
  - `profile_screen.dart` en tab Perfil (`/home/profile`); `signOut(manual: true)` para no mostrar aviso de caducidad
  - **Web robusto** (v1.3.0): `signOut` no bloquea la UI en `_googleSignIn.signOut()` (fire-and-forget con timeout); revoke global con timeout 2 s y fallback a `scope: local`
- [x] Mensajes de error amigables en login/registro (mapeo `AuthApiException` → `AuthException`)
- [x] Sesión persistente al minimizar la app (sin cierre automático en background)
  - `SessionLifecycleHandler` ya no hace `signOut` al pausar; eliminado `signOut()` en arranque de `main.dart`
- [x] Cierre de sesión tras **7 días** en background (`SessionBackground` + revalidación JWT al volver; antes 10 min / 12 h)
  - Mismo patrón que musApp; errores de red no cierran sesión (offline sigue funcionando)
- [x] Aviso en login cuando la sesión caduca por expiración del refresh token (`AuthUnauthenticated.sessionExpired`)
- [x] Campos de contraseña con icono mostrar/ocultar (`PasswordTextField`)

### F2 - Perfil de usuario

- [x] Pantalla de perfil (nombre, avatar, hogar actual)
  - `profile_screen.dart`; tab Perfil `/home/profile`
- [x] Pantalla de edición de perfil (nombre de usuario, avatar)
  - `edit_profile_screen.dart` → `/home/profile/edit`
- [x] Subida de avatar a Supabase Storage (bucket `avatars`; compresión antes de subir)
  - `ProfileRepository.uploadAvatar`; path `{userId}/avatar.jpg`; URL firmada al leer
  - Selección **solo desde galería** (`image_picker`; sin cámara); icono en el avatar (sin texto «Cambiar foto»)
- [x] Eliminar foto de perfil → avatar por defecto (`Icons.person`); `ProfileRepository.deleteAvatar` + `ProfileNotifier.removeAvatar`
- [x] Importar foto de Google al iniciar sesión si el perfil aún no tiene avatar (`AuthRepository._maybeImportGoogleAvatar`; no sobrescribe foto existente)
- [x] Moderación de avatar al seleccionar imagen (Google Cloud Vision SafeSearch vía Edge Function `moderate-image`)
  - Validación inmediata en `edit_profile_screen`; diálogo si contenido adulto/explícito; fail-closed si falla el servicio (PR #37)
- [x] **Alergias e intolerancias** editables en el perfil (migración `048_profile_allergens`; v1.3.0; custom `050`/`051` en v1.3.2)
  - Checklist en `edit_allergies_screen` → `/home/profile/allergies` con checkboxes para las 10 claves `*_free` (`allergenTagKeys` en `localized_data.dart`)
  - **Alergia/intolerancia personalizada** (última opción): claves `custom:<label>` (minúsculas, acentos, sin prefijo «sin»); hasta 10; constraint `allergens_are_valid`
  - Resumen de solo lectura en `profile_screen` (chips con icono de advertencia) cuando el usuario tiene alergias
  - `ProfileRepository.updateAllergens` + `ProfileNotifier.updateAllergens`; columna `profiles.allergens text[]`

### F3 - Hogar compartido

- [x] Pantalla de gestión del hogar (crear o unirse)
  - `household_screen.dart` → `/home/profile/household`
- [x] Crear hogar: formulario con nombre → llamada a RPC `create_household`
  - `create_household_screen.dart`
- [x] Mostrar código de invitación del hogar (copiable al portapapeles)
- [x] **Invitar por WhatsApp** — enlace HTTPS `/h/<codigo>` (App Links) + mensaje vía `share_plus`
  - Abrir enlace con app → `/home/profile/household/join?code=` con código pre-rellenado
  - Sin app → landing con nombre del hogar + CTA instalar (`036` + `share-landing`)
  - Hosting redirect `/h/:code`; AASA `/h/*`; Android `pathPrefix="/h"`
- [x] Unirse a hogar: input de código → RPC `join_household` (códigos **nuevos** de 8 caracteres, `042`; existentes de 6 siguen válidos; rate-limit de intentos)
  - `join_household_screen.dart` (`initialCode` desde deep link)
- [x] Regenerar código de invitación (solo admin del hogar)
- [x] Lista de miembros del hogar con rol (admin / miembro)
- [x] Expulsar miembro del hogar (solo admin, con confirmación modal)
- [x] Abandonar hogar (con confirmación modal)
  - RPC `leave_household`: snapshot del plan del hogar → individual (semana actual + futuras) y recálculo de lista; recetas ajenas → texto libre
- [x] Lógica de modo individual: si el usuario no tiene hogar, usa su propio planificador y lista
  - `weekly_plans` / `shopping_lists` por `user_id` en `PlannerRepository` y `ShoppingRepository`
- [x] Migración aditiva individual → hogar al **crear** / **unirse** (RF-HH-09)
  - Migración `024_household_planner_migration.sql` (aplicada en remoto 21/07/2026): `merge_user_plans_into_household` + `rebuild_shopping_from_plans` en `create_household` / `join_household`
  - Migración `026_fork_rpc_and_shopping_checked.sql` (aplicada 21/07/2026): `rebuild` preserva `is_checked`; REVOKE de RPCs internas a `authenticated`
- [x] Lectura de recetas entre co-miembros del hogar + fork «Guardar en mi recetario» desde ficha (RF-HH-11)
  - RLS `shares_household_with`; fork vía RPC `fork_recipe_into_my_book`; UI solo lectura si no es propietario

---

## Fase 3 — Recetario

### F4 - CRUD de recetas

- [x] Pantalla de lista del recetario (cards con foto, nombre y tags)
  - `recipe_list_screen.dart`; rutas anidadas en rama `/home/recipes`
- [x] Buscador de recetas por nombre
  - Debounce 300 ms; estado vacío distinto si hay filtro activo sin resultados
- [x] Filtro de recetas por etiqueta
  - Chips horizontales con tags del usuario
- [x] Pantalla de detalle de receta (todos los campos, ingredientes, pasos, nutrición)
  - `recipe_detail_screen.dart` → `/home/recipes/:id`
- [x] Pantalla/formulario de creación de receta
  - [x] Campo: nombre (obligatorio)
  - [x] Campo: foto (opcional; `image_picker` + subida a Supabase Storage bucket `recipe-photos`)
  - [x] Moderación de foto al seleccionar imagen (Google Cloud Vision SafeSearch vía Edge Function `moderate-image`; PR #37)
  - [x] Campo: raciones (obligatorio)
  - [x] Campo: tiempo de preparación (minutos, opcional)
  - [x] Campo: tiempo de cocción (minutos, opcional)
  - [x] Campo: etiquetas (chips seleccionables + opción de escribir etiqueta libre)
  - [x] Lista de ingredientes con reordenación (`ReorderableListView`)
  - [x] Lista de pasos de elaboración con reordenación
  - [x] Sección de información nutricional (calorías, proteínas, carbohidratos, grasas, fibra)
  - `recipe_form_screen.dart` → `/home/recipes/new`
- [x] Pantalla/formulario de edición de receta (misma UI que creación)
  - `/home/recipes/:id/edit`
- [x] Eliminar receta (con confirmación modal; los slots que la referencian quedan vacíos)
  - `ON DELETE SET NULL` en `plan_slots.recipe_id`

### F5 - Ingredientes

- [x] Componente `IngredientRow`: nombre, cantidad, unidad, categoría
  - `widgets/ingredient_row.dart`
- [x] Selector de unidad (lista predefinida en **singular** + campo libre; mapeo plural en `unit_mappings.dart`):
  - Peso/volumen: `g`, `kg`, `ml`, `l` (pegados a la cantidad en ficha/compra: `200g de pasta`)
  - Conteo/relativas: `unidad`, `pizca`, `cucharadita`, `cucharada`, `vaso`, `taza`, `puñado`, `hoja`, `diente`, `chorrito`, `ramita`, `rebanada`, `lámina`, `rama`, `trozo`, `filete`, `rodaja`, `lata`, `bote`, `paquete`, `sobre`
  - Plural automático si cantidad > 1 según `unitPluralMap` (editable)
- [x] Selector de categoría de ingrediente (claves estables + etiquetas localizadas):
  - `meat_fish`, `vegetables`, `fruits`, `dairy`, `grains`, `legumes`, `spices`, `oils_vinegars`, `canned`, `nuts`, `beverages`, `baking`, `frozen`, `sauces`, `other`
- [x] Defaults al crear ingrediente: unidad **`unidad`**, categoría **`Verduras`** (`defaultIngredientUnit`, `defaultIngredientCategoryKey`)
- [x] Campo cantidad más estrecho (96 px) en `IngredientRow` para dejar más espacio a unidad/categoría
- [x] Añadir/eliminar ingrediente desde el formulario de receta
  - Botones «Añadir ingrediente» / «Añadir paso» al final de cada lista (mejor UX en recetas largas)
- [x] Ampliar etiquetas sugeridas (dietas, alérgenos, estilos de cocina: sin lactosa, vegano, etc.)
- [x] Marcar ingrediente como **opcional** en formulario (`is_optional`; migración `015`)
- [x] Incluir/excluir opcionales en ficha de receta (`is_included`; checkbox; tachado si excluido; migración `016`)
  - Excluidos no se sincronizan a lista de la compra al planificar (`planner_repository._syncShoppingListAdd`)
- [x] Marcar ingrediente **al gusto** (`is_to_taste`; migración `017`): no va a lista de compra; en ficha muestra «nombre al gusto»
- [x] Campo **Consejos** en receta (`recipes.tips`; migración `017`); sección en ficha y detalle público
- [x] Pasos de elaboración **opcionales** (`recipe_steps.is_optional`; migración `017`); validación exige ≥1 paso no opcional; en ficha y detalle público se muestran con prefijo **Opcional:** en negrita (`RecipeStepText`)
- [x] Cantidad numérica obligatoria si el campo no está vacío (`FilteringTextInputFormatter` + validator)
- [x] Orden de ingredientes/pasos preservado al guardar (fix `onReorder` + `ValueKey` estable + `.order(ascending: true)`)
- [x] Formato de etiquetas unificado en ficha, compra y receta pública (`ingredient_label.dart`)
- [x] Validación al guardar: al menos **1 ingrediente no opcional** (ni al gusto) y **1 paso no opcional** (`RecipeFormData.validate`)
- [x] Lista de ingredientes en ficha: viñetas verdes (`IngredientBullet`); opcionales con **checkbox** en lugar de viñeta (columna alineada); categoría no se muestra en ficha
- [x] Rendimiento formulario en recetas largas: estado mutable in-place + `TextEditingController` (sin rebuild por tecla); `setData` en `recipeFormProvider`
- [x] `fetchRecipeDetail`: ingredientes, pasos, nutrición y foto en paralelo (`Future.wait`)
- [x] Formulario con `CustomScrollView` + `SliverReorderableList` (solo filas visibles); `RepaintBoundary` por fila; items de dropdown cacheados
- [x] Reordenar ingredientes/pasos: auto-scroll al arrastrar cerca del borde; long-press en fila o asa `drag_handle`; `proxyDecorator` con sombra
- [x] Etiquetas en tarjetas del recetario con scroll horizontal (`HorizontalTagList`; altura fija de ficha)
- [x] Glosario culinario desde recetario (FAB libro encima de «Nueva receta»)
  - Términos predefinidos + entradas personalizadas (`shared_preferences`); buscador; ruta `/home/recipes/glossary`
- [x] Categoría de ingrediente `Repostería` sustituye `Panadería` (migración `018_rename_panaderia_to_reposteria.sql`)
- [x] Marca visible de la app unificada como **Böl** (`AppBranding.displayName`; iOS/Android/web/desktop; logo lettermark ö; esquema deep link `bol://`)
  - Rebranding desde Recetea: iconos en todas las plataformas; landing Hosting; onboarding l10n; sin alias `recetea://`
- [x] Moderación de contenido en fotos de receta y avatar (`lib/core/moderation/`; Edge Function `moderate-image`)
- [x] Etiquetas sugeridas de tipo de plato: `entrante`, `plato principal`, `postre` (`recipe_constants.dart`)
- [x] Filtro de etiquetas **multi-selección** (AND) en recetario, selector/panel del planificador y Explorar
  - `TagFilterChips` (widget compartido) + `RecipeTagFilterBar` / `PublicTagFilterBar`
  - `RecipeListFilter`/`ExploreFilter` migrados de `tag` (String?) a `tags` (Set\<String\>)
  - RPC `list_public_recipes` migrado a `p_tags text[]` con `@>` para AND (`019_list_public_recipes_multi_tag.sql`)
- [x] Favoritos por usuario (`recipe_favorites`; migración `046`): estrella en la foto de la ficha; chip **Favoritos** primero en la fila de etiquetas; sync offline con cola pendiente
- [x] Orden del recetario y Explorar en «Ordenado por:» (menú); sin chips de criterio. Recetario: recientes / alfabético. Explorar: recientes / mejor valoradas
- [x] Fichas recetario/explorar a la misma altura por defecto (sin chips de categoría); pública/privada bajo raciones; autor de Explorar en fila bajo el título
- [x] Botón de recetario eliminado de la AppBar del planificador (acceso solo vía FAB del panel lateral)

### F4b — Asistente IA de recetas (PR #47)

- [x] FAB «+» del recetario → bottom sheet: crear manualmente / crear con asistente IA
- [x] Sheet de prompt + overlay bloqueante mientras genera; navega a `/home/recipes/new` con formulario pre-rellenado (no guarda directo)
  - Copy de ayuda: texto, nevera, pegar receta, **adjuntar foto** o **dictar** (`recipeAssistantDescription`)
  - Máx. 1 imagen (galería/cámara); Generar habilitado con texto y/o foto; dictado nativo (`speech_to_text`) rellena el TextField
  - Acciones a la **derecha** (cámara, galería, mic); con foto adjunta el hint pide indicaciones para procesarla (`recipeAssistantImagePromptHint`)
  - Payload `imageBase64` / `imageMimeType`; tests `recipe_assistant_image_input_test.dart`
- [x] Adaptar recetas pegadas: conservar todos los ingredientes; dividir el método en pasos accionables
- [x] Normalización en cliente: nombres en singular + mayúscula inicial; excluir agua solo de cocción
- [x] Completar ficha nutricional con IA desde detalle de receta y desde el formulario de edición (`RecipesRepository.saveNutrition`)
  - Al regenerar, se envía `existingNutrition` y el prompt pide conservar valores coherentes; `NutritionFormData` usa `int?` + `normalizeNutritionValue` (redondeo, rechaza negativos/NaN/Infinity); formulario solo dígitos
- [x] L10n (es, en, ca, eu, gl, pt, **it**) y errores localizados (offline, rate limit, no configurado, no es receta, prompt demasiado largo, imagen inválida/grande, speech no disponible)
- [x] Test unitario del mapper JSON → `RecipeFormData` (`test/recipe_assistant_mapper_test.dart`)
- [x] Título en AppBar de detalle (propia y pública): margen, scrim blanco semitransparente al expandir, ellipsis al colapsar (`RecipeAppBarTitle`)
- [x] **Orden de etiquetas estable** en ficha, tarjetas y persistencia (v1.3.0): helper `sortedRecipeTags` en `localized_data.dart` (catálogo primero, personalizadas después); aplicado en `HorizontalTagList`, detalle, Explorar, guardado y caché offline
- [x] **Asistente consciente de alergias** al crear receta (v1.3.0; adaptación supermercado + custom en v1.3.2): el cliente envía `userAllergens` del perfil; la Edge Function omite/sustituye con análogos de supermercado cuando es posible, auto-aplica etiquetas `*_free` predefinidas, señala `allergen_conflict` solo si el alérgeno es core sin sustituto, y devuelve `allergenAdjustments` (diálogo al cargar el formulario)
- [x] **Fichas de receta de altura uniforme** (v1.3.2): `RecipeCardTagsSlot` reserva siempre la fila de etiquetas; foto cuadrada vía `IntrinsicHeight` + `AspectRatio` (recetario, explorar/feed, skeleton)
- [x] **Fix offline dialog Navigator** (v1.3.2 / Sentry MEALPLANER-G): `Navigator.maybeOf` + post-frame al reconectar en `OfflineEntryListener`
- [x] **Editar receta con asistente** (`edit_recipe`): botón bajo «Elegir foto»; sheet texto/dictado; apply/undo; envía siempre `userAllergens` + `cookingPreferences`; diálogo de alérgenos; snackbar de éxito con Deshacer (~4 s, `persist: false`)
- [x] **Descartar cambios del formulario**: `PopScope(canPop: _forcePop)` siempre pasa por `_handleClose` (detecta mutaciones in-place de ingredientes/pasos/nutrición); con cambios → diálogo; sin cambios → sale
- [x] **`isIncluded` en edición asistida**: se envía en el body, schema/mapper lo conservan y se fusiona por nombre con el estado previo de ingredientes opcionales
- [x] **Dictado compartido**: `RecipeSpeechSession` reenvía `onStatus`/`onError` a la hoja activa (edit/dictate/prompt)
- [x] **Badge Pública** en detalle: etiqueta propia (`_PublicRecipeBadge`) sin `FittedBox`/`Chip` compacto para que el texto no se recorte
- [x] **Detalle / Explore / mapas / glosario**: metadata Prep/Cocción; categorías colapsables; mapas con pinch-zoom + clamp al redimensionar + reset sin inercia; filtro categorías en sheet; glosario ampliado (IT: «Spaccare (patate)»)
- [x] **Onboarding**: paso final destaca preferencias de cocina; scrim con `Path.combine` sin bandas oscuras
- [x] **Seguridad / review asistente** (desplegado): cuota tras validar; IP sin `x-real-ip`; 400 → reintento `json_object` antes de fallback de modelo; alérgenos también en pasos (ignora «evitar/sin»); scrub de tags `*_free` contradictorios; `tips`/`origin`/`nutrition` obligatorios (null OK); tags >50 → 400; pasos ≤1000 in/out; errores LLM transitorios no se convierten en `allergen_conflict`

### F4c — Modo cocina (rama `feature/cooking-mode`)

- [x] Botón **Cocinar receta** / **Continuar cocinando** en ficha de receta (`recipe_detail_screen.dart`); solo una sesión activa a la vez (diálogo para reemplazar)
- [x] Modelo `CookingSession` + `CookingSessionNotifier` (Riverpod `keepAlive`); persistencia en `SharedPreferences`; restauración al arrancar
- [x] Pantalla expandida paso a paso (`CookingScreen`): timer, grafo vertical de pasos (completados con tick verde), navegación adelante/atrás
- [x] Paso 0 sintético **Comprobar ingredientes** con lista de ingredientes de la receta
- [x] Completar paso al avanzar con flecha →; botones pausa y terminar (long-press ~1,6 s + loader + confirmación) en barra inferior
- [x] Minimizar a banner sobre bottom nav (`CookingBanner` en `home_shell.dart`); título izquierda, tiempo centrado, acciones a la derecha
- [x] **Android:** notificación persistente interactiva (`flutter_local_notifications`; cronómetro, BigText del paso, acciones pausar/continuar/terminar)
- [x] **iOS:** Live Activity (`live_activities` + extensión WidgetKit `CookingActivity`; App Group; target en `project.pbxproj` para Codemagic)
  - Título y texto del paso con `.foregroundStyle(.primary)` para contraste correcto desde el primer render (lock screen / notification centre)
- [x] Compatibilidad **web:** servicios de plataforma no-op (`kIsWeb` + `defaultTargetPlatform`; sin `dart:io` Platform)
- [x] L10n (es, en, ca, eu, gl, pt) para textos de cocina
- [x] Perfil de aprovisionamiento App Store para `com.japegomez.mealPlanner.CookingActivity` en Codemagic (manual en Apple Developer Portal)
- [x] Validación manual en dispositivo: notificación Android + Live Activity iOS + restauración tras matar la app

---

## Fase 4 — Planificador semanal

### Migraciones de base de datos

- [x] RPC `get_or_create_weekly_plan(week_start date)` → devuelve el plan de esa semana (crea si no existe)
  - Migraciones `008_planner_rpc.sql`, `011_planner_rpc_upsert.sql`, `012_planner_rpc_fix_ambiguous_week_start.sql` (upsert atómico vía RPC; parámetro `p_week_start`)
- [x] Migración `009_plan_slots_extras.sql`: columnas `is_leftover` (boolean) y `notes` (text) en `plan_slots`
  - Aplicada en remoto (27/06/2026)

### F6 - Vista semanal

- [x] Pantalla del planificador: **layout vertical móvil** (lista de días con desayuno/comida/cena apilados; sustituye el grid 7×3 del diseño inicial)
- [x] Panel lateral deslizable con recetario (buscador + tarjetas arrastrables)
  - Lista vía `recipesProvider`; se invalida al crear/borrar receta para no mostrar recetas eliminadas
  - **Overlay**: al abrirse **no** reduce el ancho de los días (se superpone); scrollbar siempre visible a la **derecha**, thumb grueso (8 px) e interactivo (`ScrollbarTheme` + `RecipePalette`)
- [x] Drag-and-drop de recetas desde el panel al planificador; autoscroll al acercarse a los bordes
- [x] **Arrastrar comidas ya asignadas** entre slots (mismo chip draggable; `moveSlot` online/offline)
- [x] **Copiar / compartir planificador** semanal como texto plano (iconos en AppBar; `planner_share.dart`)
- [x] Navegación entre semanas (flechas anterior / siguiente; etiqueta con rango de fechas)
- [x] Indicador visual de semana actual
- [x] Destacar la tarjeta del **día de hoy** con fondo verde más oscuro, borde primario y badge «Hoy»
- [x] Slot vacío: pulsar o soltar receta para añadir (texto con ellipsis si el espacio es estrecho)
- [x] Slot con receta(s): chips amplios (altura mín. 52 px, título **1 línea** + ellipsis, raciones cortas `servingsCountShort` p. ej. `2 r.`) con color según tipo (receta / sobras / texto libre)
- [x] Slot con varias recetas: lista vertical con botón «Añadir»
- [x] Desde el planificador: pulsar una receta del recetario en un slot → navegar a detalle (`/home/recipes/:id`); entradas de texto libre no navegan

### F7 - Gestión de slots

- [x] Modal/pantalla de selección de receta para un slot (lista del recetario con buscador)
- [x] Botón «Añadir texto libre» para entradas sin receta (nombre + raciones; no va a lista de la compra)
- [x] Opción **Son sobras** al mismo nivel que texto libre (RF-PLAN-10): activa modo sobras → lista sin raciones → al elegir receta se añade con `is_leftover` (sin diálogo de raciones; no va a la compra)
  - Spec: `docs/superpowers/specs/2026-07-21-planner-leftovers-picker-design.md`
- [x] Al seleccionar receta normal (tap o drag): diálogo de raciones con stepper **− / número / +** (**sin** checkbox de sobras)
  - `servings_dialog.dart` → `_ServingsStepper`
- [x] Tras confirmar raciones / sobras / texto libre: el sheet del selector se **cierra de inmediato**; el `addSlot` continúa en segundo plano (no deja el menú abierto mientras guarda)
- [x] Confirmar asignación: inserta fila en `plan_slots` y sincroniza ingredientes en `shopping_items` (si hay receta y no es sobra)
- [x] Actualización optimista de la UI (sin recarga completa al añadir/quitar)
- [x] Eliminar comida concreta de un slot (botón ✕ + confirmación; no afecta a otras del mismo slot)
  - Borra `shopping_items` vinculados por `plan_slot_id`; fallback legacy resta cantidades en filas antiguas consolidadas
  - Tras añadir/quitar: `shoppingItemsProvider.reload()` + recarga al abrir tab Compra

### F8 - Realtime (hogar)

- [x] Suscripción Supabase Realtime a cambios en `plan_slots` del plan activo
- [x] Refrescar UI del planificador al recibir cambios de otros miembros del hogar

---

## Fase 5 — Lista de la compra

### F9 - Vista y gestión de la lista

- [x] Pantalla de lista de la compra agrupada por categoría de ingrediente
  - `shopping_list_screen.dart`; agrupación en `groupShoppingItemsByCategory`
- [x] Ítem de lista: nombre, cantidad, unidad, categoría, estado (comprado / pendiente)
  - `shopping_item_tile.dart`
- [x] Ítem marcado como comprado: aparece tachado y se colapsa al final de su categoría
- [x] Marcar/desmarcar ítem comprado
- [x] Añadir ítem manualmente (modal con campos: nombre, cantidad, unidad, categoría)
  - `add_edit_item_sheet.dart`
- [x] Editar ítem (swipe para editar o tap largo en el ítem)
- [x] Eliminar ítem individual (swipe + confirmación)
- [x] Botón «Limpiar lista» con confirmación modal (elimina todos los ítems)

### F10 - Automatización desde el planificador

- [x] Al añadir receta al planificador: insertar ingredientes en `shopping_items` escalados por `(raciones elegidas / raciones de la receta)`
  - Omitido si `is_leftover = true` o si el slot es texto libre (`recipe_id` null)
  - Omitido si `is_included = false` (ingredientes opcionales excluidos en la ficha)
  - Omitido si `is_to_taste = true` (ingredientes al gusto)
  - Cantidades escaladas redondeadas a **enteros** (`_scaleQuantity` en `planner_repository`)
  - Cada ingrediente se inserta con `plan_slot_id` (sin fusionar filas entre comidas distintas)
- [x] Al eliminar receta del planificador: eliminar ítems por `plan_slot_id` o restar cantidad en datos legacy consolidados
  - `_syncShoppingListRemove` en `PlannerRepository`
- [x] Consolidación visual al mostrar la lista: ítems de recetas con mismo nombre, categoría y unidad (singular/plural normalizado vía `normalizeUnit`) se suman en pantalla y al compartir; marcar/eliminar aplica al grupo (`consolidateShoppingItems` en `shopping_provider.dart`); ítems manuales no se fusionan; edición deshabilitada en filas consolidadas

### F11 - Exportación

- [x] Botón «Compartir lista» en la pantalla de lista de la compra
- [x] Generar texto plano con los ítems agrupados por categoría
  - Formato: `• 500g de pechuga de pollo`, `• 2 unidades de huevos`, etc. (`formatShoppingItemLabel`)
- [x] Abrir diálogo de compartir del sistema (paquete `share_plus`): compatible con WhatsApp y otras apps
  - iOS/iPad: `sharePositionOrigin` obligatorio para que aparezca el share sheet

### F12 - Realtime (hogar)

- [x] Suscripción Supabase Realtime a cambios en `shopping_items` de la lista activa del hogar
  - `ShoppingItemsNotifier` → canal `shopping_items:{listId}`
- [x] Refrescar UI de la lista al recibir cambios de otros miembros del hogar

---

## CI/CD y releases

> Infraestructura de build (Fase 1) completada. `develop` integrado en `main` (PR #32, PR #33).

### Android — Google Play

- [x] Workflow Codemagic: tag `v*` → build release (AAB + IPA); `develop` → CI en GitHub Actions
- [x] `codemagic.yaml`: publicación automática a track **internal** (`publishing.google_play`, sin borrador)
- [x] Grupo env `google_play` + service account JSON en Codemagic
- [x] `versionCode`: `max(último en Play en todos los tracks, BUILD_NUMBER workflow) + 1` (PR #29)
- [x] Declaración ID de publicidad: **Sí → Analíticas** (Firebase Analytics; permiso `AD_ID` en manifiesto, PR #30)
- [x] Primera subida manual del AAB a **Pruebas internas** en Google Play Console (obligatorio la 1.ª vez)
- [x] App instalable vía enlace de testers internos
- [x] Completar ficha Play (textos, capturas, clasificación de contenido, política de privacidad)

### iOS — App Store / TestFlight

- [x] Apple Developer Program + firma iOS en Codemagic
- [x] Primer build iOS release en Codemagic (`.ipa` generado)
- [x] `codemagic.yaml`: publicación automática a **TestFlight** y envío a revisión de la App Store (`publishing.app_store_connect`)
- [x] Integración App Store Connect API en Codemagic (`Codemagic API Key`) + `APP_STORE_APPLE_ID` en yaml
- [x] Sincronización build number con TestFlight/App Store + `ITSAppUsesNonExemptEncryption=false`
- [x] Un solo artefacto IPA/AAB por workflow (evita subidas duplicadas)
- [x] App creada en App Store Connect
- [x] Testing interno TestFlight: Sign in with Apple, Google OAuth, flujo completo de la app
- [x] Completar ficha App Store Connect y **Submit for Review**
- [x] Declarar localizaciones iOS en el binario (`developmentRegion = es`, `.lproj` + `CFBundleLocalizations`) para que la ficha muestre español y el resto de idiomas de la app (v1.1.0)

---

## UX — Cuenta y feedback

- [x] Prompt de valoración en tienda (`in_app_review`) **una vez por semana**
  - `ReviewPromptService.maybeRequestReview()` con cooldown 7 días en secure storage
  - **v1.3.1:** umbrales de engagement (≥3 aperturas del home, ≥1 cambio de pestaña); no se muestra al completar onboarding en la misma sesión
  - `WeeklyReviewPrompt` en `home_shell.dart`; contadores en secure storage
- [x] CTA manual «Valorar la app» en Perfil (abre ficha de la store; sin depender de `isAvailable` previo)
- [x] Enviar feedback desde Perfil (`/home/profile/feedback`; categorías issue/feature/other; mín. 10 caracteres)
- [x] Panel de control admin (`profiles.is_admin`) para listar / filtrar / resolver o ignorar feedback
  - Migraciones `028`–`032`; RLS + guardia INSERT/UPDATE de `is_admin`
  - Validado en dispositivo (enviar feedback, acceso admin, resolver/ignorar)
- [x] Banner «Sin conexión» persistente cuando no hay red (`ConnectivityBanner` en `app.dart`; solo móvil, desactivado en web)
- [x] Diálogo de actualización de versión (`UpgradeAlert` / `upgrader` en `app.dart`)
- [x] Modo oscuro manual desde Perfil (`SwitchListTile` en `profile_screen.dart`)
  - `ThemeModeNotifier` (`theme_mode_provider.dart`) persiste preferencia en `shared_preferences`; por defecto sigue el modo del sistema hasta que el usuario lo cambia
  - `AppTheme.light`/`AppTheme.dark` cacheados como `static final` (evita recalcular `ColorScheme.fromSeed` en cada rebuild; corrige lag al cambiar de tema en web)

---

## Fase 7 — Acceso offline (móvil)

> Integrado en `develop` y release. Caché local con **Drift** + SQLite cifrado (**SQLite3MultipleCiphers** vía `hooks.user_defines.sqlite3.source = sqlite3mc`). Migración de DBs plaintext previas: `VACUUM INTO` + `PRAGMA rekey`; si el fichero es ilegible se resetea la caché (se regenera desde el servidor). **Web:** sin base de datos local ni modo offline (`kIsWeb`); probar solo en dispositivo/emulador.

### Infraestructura local

- [x] Dependencias: `drift`, `drift_dev`, `build_runner`, `sqlite3_flutter_libs`, `path_provider`, `path`, `uuid`
- [x] `AppDatabase` con tablas espejo: recetas, ingredientes, pasos, nutrición, planes, slots, listas e ítems de compra
- [x] Tablas `pending_operations` (cola de sync) e `id_mappings` (IDs temporales → reales)
- [x] `LocalCacheStore` + providers Riverpod (`local_db_provider.dart`)
- [x] Conexión nativa condicional (`database_connection_native.dart`); stub en plataformas sin FFI
- [x] Helpers: `NetworkStatus`, `isOfflineProvider`, `canEditOfflineProvider`
- [x] `SyncService`: drena `pending_operations` al reconectar e invalida providers afectados

### Repositorios local-first

- [x] `RecipesRepository`: lectura con fallback a caché; escritura offline en modo individual (sin foto)
- [x] `PlannerRepository`: slots y sync de lista de compra offline en modo individual
- [x] `ShoppingRepository`: CRUD offline en modo individual

### UI y reglas de negocio

- [x] Popup «Modo sin conexión» al entrar offline (`OfflineEntryListener`; texto distinto hogar vs individual; una vez por sesión offline)
- [x] Pestaña **Explorar** deshabilitada offline (`home_shell.dart`)
- [x] Modo **hogar** offline: solo lectura (sin edición; evita conflictos Realtime)
- [x] Fotos de receta bloqueadas offline (fail-closed, alineado con moderación)
- [x] Gating de edición en formularios, planificador, lista de compra (`canEditOfflineProvider`)
- [x] Tests: codec de formulario + helper de conectividad (`test/offline_support_test.dart`); default `unidad` si falta `unit` al deserializar

### Pendiente

- [x] Validación manual en móvil: modo avión → lectura/edición caché → reconexión → sync (individual y hogar)

---

## Backlog general (sin fase asignada)

- [x] Pantalla de Términos y Condiciones (texto estático)
  - Publicado en GitHub Pages: `docs/terminos.html`; en app: WebView `/legal/terms` → `LegalUrls.terms`
- [x] Pantalla de Política de Privacidad (texto estático)
  - Publicado en GitHub Pages: `docs/privacidad.html`; en app: WebView `/legal/privacy` → `LegalUrls.privacy`
- [x] **GitHub Pages** — documentos legales (`docs/index.html`, `terminos.html`, `privacidad.html`, `style.css`)
  - Despliegue **clásico** en el repositorio: **Settings → Pages → Deploy from a branch → `/docs`**
  - Sin workflow de GitHub Actions (eliminado `.github/workflows/pages.yml`)
  - URL base: `https://japegomez.github.io/Bol/` (override opcional: `--dart-define=LEGAL_BASE_URL=...`; repo renombrado)
- [x] Flujo de eliminación de cuenta (derecho de supresión RGPD)
  - RPC `delete_user_account` (migración `010`); pantalla Perfil → Eliminar cuenta
  - Pendiente: aplicar migración `010` en Supabase remoto
- [x] Onboarding para nuevos usuarios (tour guiado tipo **spotlight**)
  - `OnboardingOverlay` fullscreen: scrim oscuro, halo pulsante, tarjeta contextual junto al elemento resaltado
  - **11 pasos** con highlights simples o múltiples (recetario: lupa + glosario; compra: intro + FAB + compartir; comunidad: intro + feed; perfil: Editar perfil + alergias + Mi hogar)
  - Navegación con flechas circulares; indicadores de progreso animados; `OnboardingTargets` con `GlobalKey` por widget
  - Completado persistido por `userId` en `SharedPreferences`; bottom nav bloqueado durante el tour
  - Textos en 6 idiomas; PR #43 (v1 tarjeta inferior), rediseño en develop / PR #46
- [x] Icono de app y splash screen
  - `flutter_launcher_icons`; assets en `docs/store-assets/` (PR #15)
- [x] Protección de ramas `main` / `develop` en GitHub
- [x] Tests unitarios: lógica de consolidación de lista de la compra (`test/shopping_item_consolidation_test.dart`)
- [x] Tests unitarios: escalado de ingredientes al planificar
  - `test/ingredient_scaling_test.dart` (`servingsScale` + `scaleIngredientQuantity`)
  - También: `test/session_background_test.dart` (timeout 7 días); mensajes de alérgenos + `resolveAdjustedAllergens`

---

## Fase 6 — Red social

> Integrada en `main` (PR #31). Migraciones `013_social` y `014_recipe_forked_from` aplicadas en remoto (28/06/2026).

### Migraciones de base de datos

- [x] Añadir tabla `recipe_ratings` (usuario, receta, puntuación 1–5)
  - Migración `013_social.sql`
- [x] Añadir tabla `follows` (follower_id, following_id)
- [x] RPC `list_public_recipes(filters)` con paginación y ordenación por valoración / fecha
- [x] Actualizar RLS en `recipes`: lectura pública si `is_public = true` (+ ingredientes, pasos, nutrición, fotos y avatares de autores)
- [x] Migración `014_recipe_forked_from.sql`: columna `forked_from_id`; constraint que impide publicar recetas forkeadas

### F13 - Recetas públicas

- [x] Campo «Publicar receta» (toggle) en formulario de creación/edición
- [x] Aviso al publicar: la receta será visible para todos los usuarios
- [x] Cambiar visibilidad desde detalle de receta (toggle con confirmación publicar / hacer privada)
- [x] Recetas forkeadas no se pueden publicar (UI + backend)

### F14 - Descubrimiento

- [x] Pantalla de exploración de recetas públicas (buscador + filtros por etiqueta)
  - Tab **Explorar** (primera posición en bottom nav: Explorar | Recetario | **Planificador** | Compra | Perfil)
- [x] Paginación / scroll infinito (10 recetas por página)
- [x] Orden por defecto: fecha de creación (más reciente primero); indicador «Ordenado por: …» con icono debajo de etiquetas
- [x] Tarjeta de receta pública: foto cuadrada a la **altura compartida por defecto** con las fichas del recetario (sin chips de categoría); título/autor/valoración compactos; etiquetas en fila a **ancho completo** debajo de la foto (`PublicRecipeCard`; `RecipePhotoPlaceholder` con color de tema)
- [x] Detalle de receta pública: fecha de creación visible junto a valoración y raciones

### F15 - Interacción social

- [x] Guardar receta pública de otro usuario en el recetario propio (fork)
  - RPC atómica `fork_recipe_into_my_book` (migración `026`); también usada desde fork de hogar / enlace compartido
  - Si hay ingredientes opcionales: aviso informativo + botones **Cerrar** / **Editar receta** (`fork_optional_ingredients_dialog.dart`)
  - Fork copia todos los ingredientes; el usuario ajusta inclusión en su ficha
  - **No** se puede forkear la propia receta (UI + `social_repository.forkRecipe`)
- [x] Detalle de receta pública: «Receta creada por » + nombre (enlace) o «ti» si es propia
- [x] Valorar receta pública (1–5 estrellas; una valoración por usuario por receta)
- [x] Seguir a otro usuario (botón en perfil público; acceso desde nombre del autor en tarjeta o detalle)
- [x] Feed: recetas recientes de usuarios a los que sigo (`/home/explore/feed`)
  - Filtro por etiquetas (mismo componente que Explorar); orden fijo por fecha de creación; indicador «Ordenado por: Más reciente»
- [x] Perfil público: foto, nombre, recetas publicadas y valoración media (`/home/explore/user/:userId`)
  - Pendiente: campo bio en perfil (no existe en esquema `profiles`)

---

## Próximas tareas recomendadas

1. **Mergear** PR [#141](https://github.com/Japegomez/Bol/pull/141) (`develop` → `main`), validar tag/Codemagic y **probar en Android la actualización** desde la versión publicada (`docs/pending-work.md`).
2. **Validar en dispositivo** editar con asistente: apply/undo, `isIncluded` de opcionales, snackbar ~4 s, alergias (también en pasos), descartar con X/atrás tras editar ingredientes sin rebuild.
3. **Validar en dispositivo** dictado al cerrar/reabrir sheets; mapas zoom/reset/scroll a 1×; badge **Pública**; onboarding preferencias.
4. **Validar en dispositivo** Explore: sheet de categorías, zoom en mapas, detalle Prep/Cocción y categorías colapsables.
5. **Validar en dispositivo** assistant (crear): dictado; foto; nutrición; cuotas (inputs inválidos **no** consumen cuota).
6. **Validar compartir** (prueba cerrada): enlace privado token-gated → ficha → fork; revoke; caducado; vista previa con foto en un chat real de WhatsApp.
7. **Validar en dispositivo** invitación hogar: WhatsApp → App Links → unirse.
8. **Validar planner** / modo cocina / offline cifrado en dispositivo.
9. **Backlog seguridad** (`docs/pending-work.md`): C5 moderación en upload; migración `053` + `VALIDATE CONSTRAINT` si aún pendiente.
