# CatSoul — Las Nueve Vidas 🐱⚔️

Juego de aventura 3D **offline** para Android hecho con **Godot 4.4.1 (GDScript)**.
Eres un gato guerrero que explora la aldea de la **Plaza Luna**, el **Bosque Susurrante**, el **Lago Espejo** y las **Ruinas Antiguas**, y se enfrenta a las cuatro oleadas y al jefe de la **Mazmorra de las Sombras**.

- 100 % local: **no necesita conexión a internet** ni tiene dependencias de red en tiempo de ejecución (el APK ni siquiera pide el permiso `INTERNET`).
- Todos los modelos 3D, iconos, tipografías, música y efectos de sonido son locales y procedurales.
- Diseñado para pantallas táctiles (joystick virtual izquierdo + botones a la derecha), con soporte de teclado/ratón para escritorio.

---

## 📥 Descargar el APK

El APK se compila automáticamente en GitHub Actions (`.github/workflows/build-android.yml`) en cada `push` a `main` y en cada tag `v*`:

1. **Releases** (recomendado): abre la pestaña [Releases](../../releases) del repositorio y descarga `CatSoul.apk` de la última versión (`v1.0.0`, `v1.0.1`, …).
2. **Artefactos de Actions**: entra en [Actions](../../actions) → workflow **Build CatSoul APK** → último run → sección **Artifacts** → `CatSoul-apk-<número>`. Los artefactos caducan a los 30 días.
3. **Telegram**: si el repositorio tiene configurados los secretos `TELEGRAM_BOT_TOKEN` y `TELEGRAM_CHAT_ID`, el workflow envía además el APK por Telegram al chat indicado.

Instala el APK en un dispositivo Android **ARM64** (Android 6.0 o superior; el proyecto apunta a `minSdk` 24 y `targetSdk` 34) permitiendo la instalación de orígenes desconocidos.

---

## 🎮 Controles

| Acción | Táctil | Teclado / ratón |
|---|---|---|
| Moverse | Joystick virtual izquierdo | `W A S D` / flechas |
| Atacar | Botón rojo (mantener para combos) | `Espacio` / clic izquierdo |
| Esquivar (invulnerable un instante) | Botón amarillo | `Shift` |
| Interactuar (hablar, abrir cofres, carteles, portal) | Botón contextual | `E` |
| Poción | Botón verde con contador | `Q` |
| Rotar cámara | Arrastrar con el dedo en la zona de juego | Arrastrar con el ratón |
| Pausa | Botón superior derecho | `Esc` |

---

## ✨ Contenido del juego

- **Pantalla de carga**: logo animado, barra de progreso real (carga en hilo del menú), consejo aleatorio y paso rápido al tocar.
- **Menú principal**: gato 3D animado de fondo con tu skin y arma equipadas, monedas/nivel, cambio rápido de idioma (ES/EN), Jugar · Tienda · Inventario · Ajustes · Créditos · Salir.
- **Mundo abierto 3D**: plaza con el Gran Árbol de la Luna, casas, farolas, lago con nenúfares, ruinas con círculo mágico y cristales, bosque con tres tipos de árboles, partículas ambientales, niebla y sky procedural.
  - 4 NPCs (Anciana Mistral, Mercader Nube, Guardián del Portal, el gatito Bigotes), 4 carteles de zona, 5 cofres con monedas y el portal a la mazmorra.
  - Minimapa circular con marcadores de NPCs, cofres (desaparecen al abrirlos) y portal.
- **Mazmorra instanciada**: arena fría con pilares, cristales y partículas; **4 oleadas** (limos, murciélagos, gólems y el **Rey Demonio Felino** con ataque en área e invocación de murciélagos), barra de vida del jefe, bonus por oleada y bonus de victoria.
- **Combate**: ataque cuerpo a cuerpo con arco, retroceso, números de daño, partículas, esquiva con invulnerabilidad, pociones, robo de vida con la Garra Doble.
- **Resultados**: pantalla de victoria/derrota con oleada alcanzada, enemigos, monedas ganadas/perdidas, XP, tiempo, nivel y récords.
- **Tienda**: 8 gatos, 4 armas, 3 niveles de vida, 3 niveles de energía y pociones; vista previa 3D rotatable (arrastra) y compra/equipado al instante.
- **Inventario**: estadísticas, XP, gatos y armas en posesión para equipar, y pociones.
- **Ajustes**: calidad gráfica (Baja / Media / Alta / Automática), volumen de música y SFX, sensibilidad de joystick y cámara, idioma ES/EN y borrado de progreso con confirmación.
- **Guardado**: `user://save.json` (monedas, nivel, XP, armas, gatos, cofres abiertos, récords de la mazmorra y ajustes).

### Personajes y equilibrio

| Elemento | Detalles |
|---|---|
| Vida máxima | `100 + (nivel-1)·6 + nivel_corazón·15` |
| Energía máxima | `100 + nivel_energía·20` |
| XP para subir | `60 + (nivel-1)·45`; cada nivel da +6 vida máx. y +20 monedas |
| Gatos | Clásico, Medianoche, Nieve, Siames, Menta, Sakura, Tigre, Cósmico |
| Armas | Katana Básica, Espada Corta, Katana Élite, Garra Doble (15 % robo de vida) |
| Enemigos | Limo Sombrío (42 PV), Murciélago Veloz (26 PV), Gólem de Piedra (115 PV), Rey Demonio Felino (430 PV) |
| Oleadas | 1) 4 limos · 2) 3 limos + 3 murciélagos · 3) 2 gólems + 2 limos + 3 murciélagos · 4) jefe + 2 murciélagos |
| Economía | Empiezas con 60 monedas y 1 poción; poción = 25 monedas, cura 45 PV, máximo 9 |

---

## 🛠️ Compilar en local

### Requisitos

- **Godot 4.4.1-stable** (editor + plantillas de exportación). Descarga: <https://godotengine.org/download/archive/4.4.1-stable/>
- **Plantillas de exportación 4.4.1** instaladas en `~/.local/share/godot/export_templates/4.4.1.stable/` (o `%APPDATA%\Godot\export_templates\4.4.1.stable\` en Windows). Deben estar `android_release.apk`, `android_debug.apk` y `android_source.zip`.
- **Android SDK** con `platform-tools`, `platforms;android-34` y `build-tools;34.0.0`, más **JDK 17**.
- **Python 3** y **ffmpeg** (con `libvorbis`) para generar el audio.
- Un **keystore de depuración** para firmar el APK.

### 1. Clonar

```bash
git clone https://github.com/saske7779/catsoul.git
cd catsoul
```

### 2. Generar el audio (WAV → OGG Vorbis)

```bash
bash tools/build_audio.sh
```

Esto sintetiza con Python puro la música (`menu`, `world`, `dungeon`) y los 9 efectos (`attack`, `damage`, `buy`, `portal`, `chest`, `click`, `dodge`, `victory`, `levelup`) y los convierte a OGG mono 44.1 kHz en `assets/audio/music/` y `assets/audio/sfx/`. Los OGG no se versionan porque el workflow los regenera en cada compilación.

### 3. Configurar Godot para Android

1. Abre el proyecto una vez en el editor (`godot --path . --editor`) para que se importen los recursos.
2. En **Editor → Editor Settings → Export → Android** indica:
   - *Android Sdk Path*: ruta de tu SDK (p. ej. `~/Android/Sdk`).
   - *Java Sdk Path*: ruta del JDK 17.
   - *Debug Keystore*, *Keystore User* (`androiddebugkey`) y *Keystore Pass* (`android`).
3. Si no tienes keystore de depuración:

```bash
keytool -genkeypair -v -keystore ~/debug.keystore -alias androiddebugkey \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass android -keypass android \
  -dname "CN=Android Debug,O=Android,C=US"
```

### 4. Exportar el APK

```bash
mkdir -p build
godot --headless --path . --import
godot --headless --path . --export-release "Android" build/CatSoul.apk
```

El preset `Android` (en `export_presets.cfg`) usa la plantilla preinstalada (sin Gradle), solo `arm64-v8a`, firma con el keystore de depuración, nombre `CatSoul`, paquete `com.saske.catsoul`, versión `1.0.0` (código 1) y **sin** permiso de internet.

### 5. Probar en escritorio

```bash
godot --path .
```

### Compilación automática (CI)

`.github/workflows/build-android.yml` hace todo lo anterior en `ubuntu-latest`: instala JDK 17, Android SDK (`platform-tools`, `platforms;android-34`, `build-tools;34.0.0`), Godot 4.4.1 y sus plantillas, genera el audio con `ffmpeg`, crea el keystore, importa, comprueba scripts/escenas (`tools/check_scripts.gd`), ejecuta una prueba de humo sin ventana que instancia las 9 escenas reales (`tools/smoke_test.gd`) y falla ante cualquier error de script, exporta con `--export-release "Android"`, verifica que el APK no supere 60 MB, lo sube como artefacto, lo envía por Telegram (secretos `TELEGRAM_BOT_TOKEN` y `TELEGRAM_CHAT_ID`) y, en tags `v*`, crea la Release con el APK.

Configurar los secretos (una sola vez, con GitHub CLI):

```bash
gh secret set TELEGRAM_BOT_TOKEN --repo saske7779/catsoul
gh secret set TELEGRAM_CHAT_ID --repo saske7779/catsoul
```

---

## 🗂️ Estructura del proyecto

```
project.godot              Configuración (Godot 4.4, Mobile, 1280×720, autoloads)
export_presets.cfg         Preset "Android" (arm64-v8a, sin Gradle, sin internet)
scenes/                    9 escenas mínimas (raíz + script; la UI y el 3D se construyen por código)
  splash · main_menu · world · dungeon · shop · inventory · settings · credits · results
scripts/
  core/                    Autoloads y datos
    loc.gd                 Textos ES/EN (autoload Loc)
    game_data.gd           Estado + guardado user://save.json (autoload GameData)
    catalog.gd             Catálogo: gatos, armas, mejoras, enemigos, oleadas, cofres, consejos
    quality.gd             Calidad gráfica Baja/Media/Alta/Auto
    audio_manager.gd       Música con crossfade + pool de SFX (autoload AudioManager)
    router.gd              Cambio de escena con fundido (autoload Router)
  gfx/                     MF (mallas/materiales), FX (partículas), CatModel, EnemyModel, EnvKit
  game/                    player, enemy, world, dungeon, hud, touch_button, virtual_joystick,
                           minimap, pause_menu, interactable
  ui/                      ui_kit (tema y widgets), preview_stage, splash, main_menu, shop,
                           inventory, settings_panel, settings, credits, results
assets/
  fonts/                   Poppins (Medium/SemiBold/Bold) + Lilita One + licencias OFL
  icons/                   25 iconos SVG propios
  icon.png, icon_192.png, icon_foreground_432.png, icon_background_432.png, icon.svg
  audio/music|sfx          OGG generados (no versionados)
tools/
  gen_audio.py             Sintetizador procedural (Python puro)
  build_audio.sh           WAV → OGG Vorbis 44.1 kHz mono
  gen_icons.py             Generador de PNG del icono (Python puro)
  ci_editor_settings.py    Configura Godot para Android en CI
  check_scripts.gd/.tscn   Comprobación de scripts, escenas, iconos, audio y catálogo en CI
  smoke_test.gd/.tscn      Prueba de humo headless: instancia todas las escenas y detecta errores
.github/workflows/build-android.yml
```

Arquitectura resumida: los `.tscn` solo contienen el nodo raíz con su script; cada escena construye su interfaz y su mundo 3D mediante código (`UiKit`, `MF`, `EnvKit`, `FX`), lo que mantiene el repositorio ligero y el APK pequeño.

### Guardado (`user://save.json`)

```json
{
  "version": 1,
  "money": 60,
  "level": 1,
  "xp": 0,
  "inventory": {"potion": 1},
  "owned_skins": ["classic"],
  "owned_weapons": ["katana_basic"],
  "equipped_skin": "classic",
  "equipped_weapon": "katana_basic",
  "health_tier": 0,
  "energy_tier": 0,
  "opened_chests": [],
  "dungeon_best_wave": 0,
  "dungeon_clears": 0,
  "dungeon_best_time": 0.0,
  "total_kills": 0,
  "total_money_earned": 0,
  "settings": {"quality": "auto", "music": 0.7, "sfx": 0.85, "joystick": 1.0, "camera": 1.0, "lang": "es"}
}
```

---

## 📊 Objetivos técnicos

| Objetivo | Cómo se cumple |
|---|---|
| APK ≤ 60 MB | Sin Gradle, solo arm64-v8a, modelos procedurales, texturas mínimas (iconos 192–512 px), OGG mono. El CI falla si el APK supera 60 000 000 bytes. |
| RAM ≤ 300 MB | Renderizador `mobile`, pocas luces dinámicas, partículas ligeras, escenas pequeñas, sin sombras en calidad Baja. |
| 30–60 FPS | Calidad Automática (elige Baja/Media/Alta según el dispositivo), `max_fps`, MSAA solo en Alta, sombras solo en Media/Alta. |
| Texturas ETC2/ASTC ≤ 1024 px | `textures/vram_compression/import_etc2_astc=true`; todos los PNG miden 192–512 px. |
| ≤ 5 000 triángulos por personaje | Gato, enemigos y NPCs hechos con primitivas low-poly (esferas, cilindros, cajas y prismas de pocos segmentos). |
| Audio mono 44.1 kHz | `ffmpeg -ac 1 -ar 44100 -c:a libvorbis -q:a 4`. |
| Sin red | No hay peticiones HTTP en el juego; `permissions/internet=false`. |
| Táctil + área segura | Controles en pantalla con `TouchButton`/`VirtualJoystick` y HUD que respeta el área segura del dispositivo. |

---

## 🎨 Créditos y licencias

- **Código, diseño, modelos 3D, iconos SVG, música y SFX**: procedurales, creados para este proyecto (MIT).
- **Godot Engine 4.4** — MIT License.
- **Poppins** (Medium, SemiBold, Bold) — Indian Type Foundry, SIL Open Font License 1.1 (`assets/fonts/OFL-poppins.txt`).
- **Lilita One** — Juan Montoreano, SIL Open Font License 1.1 (`assets/fonts/OFL-lilitaone.txt`).

---

## 🗺️ Hoja de ruta (fuera del alcance de esta versión)

CatSoul 1.0 es una experiencia **local y offline**. Estas funciones **no** están implementadas y quedan documentadas como posibles ampliaciones futuras:

- Chat en línea entre jugadores.
- Multijugador cooperativo o competitivo.
- Casas de subastas e intercambio de objetos.
- Banco compartido entre cuentas.
- Pagos con USDT u otras criptomonedas.
- Pase VIP y compras dentro de la aplicación.
- Clasificaciones diarias, semanales y mensuales.
- Casas propias (viviendas personalizables) y vehículos (coches).

Cualquier función en línea requeriría un backend propio y, por tanto, quedará en un proyecto separado; el cliente actual no incluye SDKs de red ni de pagos.
