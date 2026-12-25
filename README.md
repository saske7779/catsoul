# CatSoul — Las Nueve Vidas 🐱⚔️

Juego de aventura 3D **offline** para Android hecho con **Godot 4.4.1 (GDScript)**.
Eres un gato guerrero que explora la aldea de la **Plaza Luna** y sus alrededores —el **Bosque Susurrante**, el **Lago Espejo**, las **Ruinas Antiguas**, el **Mercado de las Luces**, el **Parque de los Susurros** y la **Playa de la Luna**—, compra y amuebla tu propia **casa**, elige entre **12 gatos**, **13 armas con roles y ataques especiales** y **5 mascotas**, y se enfrenta a los **3 pisos** (13 oleadas) de la **Mazmorra de las Sombras** con enemigos de nivel aleatorio cada vez más listos.

- 100 % local: **no necesita conexión a internet** ni tiene dependencias de red en tiempo de ejecución (el APK ni siquiera pide el permiso `INTERNET`).
- Todos los modelos 3D, iconos, tipografías, música y efectos de sonido son locales y procedurales.
- Diseñado para pantallas táctiles (joystick virtual izquierdo + botones a la derecha), con soporte de teclado/ratón para escritorio.

---

## 📥 Descargar el APK

El APK se compila automáticamente en GitHub Actions (`.github/workflows/build-android.yml`) en cada `push` a `main` y en cada tag `v*`:

1. **Releases** (recomendado): abre la pestaña [Releases](../../releases) del repositorio y descarga `CatSoul.apk` de la última versión (`v1.0.0`, `v1.1.0`, `v1.2.0`).
2. **Artefactos de Actions**: entra en [Actions](../../actions) → workflow **Build CatSoul APK** → último run → sección **Artifacts** → `CatSoul-apk-<número>`. Los artefactos caducan a los 30 días.
3. **Telegram**: si el repositorio tiene configurados los secretos `TELEGRAM_BOT_TOKEN` y `TELEGRAM_CHAT_ID`, el workflow envía además el APK por Telegram al chat indicado.

Instala el APK en un dispositivo Android **ARM64** (Android 6.0 o superior; el proyecto apunta a `minSdk` 24 y `targetSdk` 34) permitiendo la instalación de orígenes desconocidos.

---

## 🎮 Controles

| Acción | Táctil | Teclado / ratón |
|---|---|---|
| Moverse | Joystick virtual izquierdo | `W A S D` / flechas |
| Atacar (según el arma: cono, proyectil, embestida o nova) | Botón rojo (mantener para combos) | `Espacio` / clic izquierdo |
| Esquivar (invulnerable un instante) | Botón amarillo | `Shift` |
| Interactuar (hablar, comprar casas, abrir cofres, carteles, portal, puertas) | Botón contextual | `E` |
| Poción | Botón verde con contador | `Q` |
| Rotar cámara | Arrastrar con el dedo en la zona de juego | Arrastrar con el ratón |
| Pausa | Botón superior derecho | `Esc` |

Dentro de la casa, el botón **Casa** (arriba en el centro) abre el panel de mobiliario, comida, invitados y compañeros; en el mundo, los diálogos con NPCs y las puertas usan el botón de interactuar.

---

## ✨ Contenido del juego (v1.2.0)

- **Pantalla de carga**: logo animado, barra de progreso real (carga en hilo del menú), consejo aleatorio y paso rápido al tocar.
- **Menú principal**: gato 3D animado de fondo con tu skin y arma equipadas, monedas/nivel, cambio rápido de idioma (ES/EN), Jugar · Tienda · Inventario · Ajustes · Créditos · Salir.
- **Mundo abierto 3D ampliado**: plaza con el **Gran Árbol de la Luna** en el centro, fuente de los deseos, arco y estatuas, casas comprables, farolas, lago con nenúfares y natación, río con puente de madera, ruinas con círculo mágico y cristales, bosque con tres tipos de árboles, mercado con puestos de colores, parque con templete y bancos, playa con arena, palmeras y mar; partículas ambientales, niebla y sky procedural.
  - 4 NPCs (Anciana Mistral, Mercader Nube, Guardián del Portal, el gatito Bigotes), 7 carteles de zona, 8 cofres con monedas y el portal a la mazmorra.
  - 4 casas exteriores con puerta interactiva (Bosque, Luna, Jardín y Sakura).
  - Minimapa circular con marcadores de NPCs, cofres (desaparecen al abrirlos), portal y casas.
- **Mazmorra de 3 pisos**: cada piso tiene su propia paleta visual, multiplicadores de vida/daño/monedas y oleadas propias (**4 + 4 + 5 = 13 oleadas**), con jefe al final de cada piso (Rey Demonio Felino y sus variantes más fuertes). Al caer un jefe se abre el portal al siguiente piso; cada piso se puede jugar directamente desde el portal.
- **Enemigos inteligentes y escalados**: nivel aleatorio según la dificultad del piso (y del número de piso), IA que telegrafía golpes, rodea, esquiva en diagonal, embiste y se coordina; los murciélagos flanquean y los gólems y jefes usan ataques en área e invocaciones.
- **Armas con rol y ataque especial** (6 roles: Espadachín 🗡, Ninja 🥷, Mago 🧙, Bárbaro 🪓, Caballero 🛡, Felino salvaje 🐾): cada una tiene daño, velocidad, alcance, robo de vida y especial propios —tajo en cono, proyectil explosivo, embestida cortante y estallido lunar— con animaciones y efectos distintos.
- **Mascotas comprables** (5): Gatito Mochi (+XP), Zorro Astuto (+velocidad), Lechuza Sabia (+daño), Dragón Miniatura (+monedas) y Espíritu Guardián (+vida). Se equipan en la tienda y te acompañan y dan su bonus en el mundo y en la mazmorra.
- **Casas propias**: compra una casa (Bosque 1200, Luna 1800, Jardín 2600, Sakura 3600 monedas), entra y decora su interior con **6 rincones** y **9 muebles** (sofá, mesa, estantería, planta, lámpara, rascador, chimenea, acuario y cuadro). Puedes vender muebles (recuperas la mitad), **cocinar** 3 platos con mejoras temporales (sopa +20 % velocidad, estofado +25 % daño, tarta +30 % XP durante 5 minutos) e **invitar hasta 2 invitados** (Guía, Mercader, Guardián) que pasean por la casa.
- **Co-op local offline**: elige hasta 2 compañeros felinos (Luna, Trueno y Canela) en el diálogo de la Anciana, el Mercader o desde la casa. Los aliados controlados por IA te siguen por el mundo, entran contigo a la mazmorra y a tu casa y luchan a tu lado (su daño escala con tu arma, tu nivel y el piso).
- **Combate**: ataque con arco, retroceso, números de daño, partículas, esquiva con invulnerabilidad, pociones, robo de vida y efectos de sonido propios de salto y chapuzón.
- **Resultados**: victoria/derrota con oleada alcanzada, piso alcanzado, enemigos, monedas ganadas/perdidas, XP, tiempo, nivel y récords.
- **Tienda**: pestañas de 12 gatos, 13 armas (con rol y especial visibles), 5 mascotas, mejoras (3 niveles de vida, 3 de energía y pociones); vista previa 3D rotatable (arrastra) y compra/equipado al instante.
- **Inventario**: estadísticas, XP, gatos, armas y mascotas en posesión para equipar, carga actual (rol, especial, mascota, compañeros y mejora activa) y pociones.
- **Ajustes**: calidad gráfica (Baja / Media / Alta / Automática), volumen de música y SFX, sensibilidad de joystick y cámara, idioma ES/EN y borrado de progreso con confirmación.
- **Guardado**: `user://save.json` versión 2 (monedas, nivel, XP, armas, gatos, mascotas, casas compradas, muebles, invitados, compañeros, mejora de comida activa, cofres abiertos, récords de la mazmorra y ajustes).

### Personajes y equilibrio

| Elemento | Detalles |
|---|---|
| Vida máxima | `100 + (nivel-1)·6 + nivel_corazón·15` |
| Energía máxima | `100 + nivel_energía·20` |
| XP para subir | `60 + (nivel-1)·45`; cada nivel da +6 vida máx. y +20 monedas |
| Gatos (12) | Clásico, Medianoche, Nieve, Siames, Menta, Sakura, Tigre, Cósmico, Esmoquin, Calicó, Aurora, Lava |
| Roles (6) | Espadachín (equilibrado), Ninja (rápido, a distancia/embestida), Mago (proyectiles y nova), Bárbaro (lento y devastador con robo de vida), Caballero (lanza de gran alcance), Felino salvaje (garras gemelas con drenaje) |
| Armas (13) | Katana Básica, Espada Corta, Katana Élite, Tanto Ninja, Shuriken de Fulgor, Hoja de Sombra, Bastón Arcano, Varita Estelar, Orbe Lunar, Hacha Berserker, Mandoble, Lanza Real, Garra Doble |
| Especiales | Tajo en cono · Proyectil explosivo · Embestida cortante · Estallido lunar (área) |
| Mascotas (5) | Mochi (+XP), Zorro (+velocidad), Lechuza (+daño), Dragón (+monedas), Espíritu (+vida) |
| Compañeros (3) | Luna (8 de daño), Trueno (11 de daño), Canela (7 de daño con garras) — hasta 2 en el equipo |
| Enemigos | Limo Sombrío (42 PV), Murciélago Veloz (26 PV), Gólem de Piedra (115 PV), Rey Demonio Felino (430 PV); se escalan por piso (×1,0 / ×1,5 / ×2,1 de vida) y nivel aleatorio |
| Pisos de la mazmorra | 1) 4 oleadas · 2) 4 oleadas · 3) 5 oleadas; jefe al final de cada piso y bonus de victoria de 75 monedas |
| Casas | Bosque (1200), Luna (1800), Jardín (2600), Sakura (3600); 6 rincones y 9 muebles; comida: sopa 30, estofado 40, tarta 55 monedas (5 min de mejora) |
| Economía | Empiezas con 60 monedas y 1 poción; poción = 25 monedas, cura 45 PV, máximo 9 |

---

## 🖼️ Galería conceptual

En [`docs/concept/`](docs/concept/) hay ilustraciones conceptuales de CatSoul 1.2 (mundo, mazmorra de 3 pisos, armas y roles, casas y mascotas). Son **ilustraciones generadas por código** (PNG/SVG propios hechos con Python puro, no capturas del juego) y se incluyen solo como referencia visual del diseño.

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

Esto sintetiza con Python puro la música (`menu`, `world`, `dungeon`) y los 11 efectos (`attack`, `damage`, `buy`, `portal`, `chest`, `click`, `dodge`, `victory`, `levelup`, `jump`, `splash`) y los convierte a OGG mono 44.1 kHz en `assets/audio/music/` y `assets/audio/sfx/`. Los OGG no se versionan porque el workflow los regenera en cada compilación.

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

El preset `Android` (en `export_presets.cfg`) usa la plantilla preinstalada (sin Gradle), solo `arm64-v8a`, firma con el keystore de depuración, nombre `CatSoul`, paquete `com.saske.catsoul`, versión `1.2.0` (código 3) y **sin** permiso de internet.

### 5. Probar en escritorio

```bash
godot --path .
```

### Compilación automática (CI)

`.github/workflows/build-android.yml` hace todo lo anterior en `ubuntu-latest`: instala JDK 17, Android SDK (`platform-tools`, `platforms;android-34`, `build-tools;34.0.0`), Godot 4.4.1 y sus plantillas, genera el audio con `ffmpeg`, crea el keystore, importa, comprueba scripts, escenas y catálogo (`tools/check_scripts.gd`), ejecuta una prueba de humo sin ventana que instancia las 10 escenas reales con múltiples casos (mundo con seguidores, mazmorra en los 3 pisos, casas, tienda con mascotas, etc. en `tools/smoke_test.gd`) y falla ante cualquier error de script, exporta con `--export-release "Android"`, verifica que el APK no supere 60 MB, lo sube como artefacto, lo envía por Telegram (secretos `TELEGRAM_BOT_TOKEN` y `TELEGRAM_CHAT_ID`) y, en tags `v*`, crea la Release con el APK.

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
scenes/                    10 escenas mínimas (raíz + script; la UI y el 3D se construyen por código)
  splash · main_menu · world · dungeon · house · shop · inventory · settings · credits · results
scripts/
  core/                    Autoloads y datos
    loc.gd                 Textos ES/EN (autoload Loc)
    game_data.gd           Estado + guardado user://save.json v2 (autoload GameData)
    catalog.gd             Catálogo: 12 gatos, 13 armas y 6 roles, 5 mascotas, 3 compañeros,
                           3 pisos y 13 oleadas, 4 casas, 9 muebles, 3 comidas, 8 cofres, consejos
    quality.gd             Calidad gráfica Baja/Media/Alta/Auto
    audio_manager.gd       Música con crossfade + pool de SFX (autoload AudioManager)
    router.gd              Cambio de escena con fundido (autoload Router)
  gfx/                     MF (mallas/materiales), FX (partículas), CatModel, EnemyModel, PetModel, EnvKit
  game/                    player, enemy, ally, pet_follower, world, dungeon, house, hud,
                           touch_button, virtual_joystick, minimap, pause_menu, interactable
  ui/                      ui_kit (tema y widgets), preview_stage, splash, main_menu, shop,
                           inventory, settings_panel, settings, credits, results
assets/
  fonts/                   Poppins (Medium/SemiBold/Bold) + Lilita One + licencias OFL
  icons/                   27 iconos SVG propios
  icon.png, icon_192.png, icon_foreground_432.png, icon_background_432.png, icon.svg
  audio/music|sfx          OGG generados (no versionados)
docs/concept/              Ilustraciones conceptuales generadas por código (no son capturas)
tools/
  gen_audio.py             Sintetizador procedural (Python puro)
  build_audio.sh           WAV → OGG Vorbis 44.1 kHz mono
  gen_icons.py             Generador de PNG del icono (Python puro)
  gen_concept.py           Generador de las ilustraciones de docs/concept/ (Python puro)
  ci_editor_settings.py    Configura Godot para Android en CI
  check_scripts.gd/.tscn   Comprobación de scripts, escenas, iconos, audio, catálogo y textos en CI
  smoke_test.gd/.tscn      Prueba de humo headless: instancia todas las escenas y detecta errores
.github/workflows/build-android.yml
```

Arquitectura resumida: los `.tscn` solo contienen el nodo raíz con su script; cada escena construye su interfaz y su mundo 3D mediante código (`UiKit`, `MF`, `EnvKit`, `FX`), lo que mantiene el repositorio ligero y el APK pequeño.

### Guardado (`user://save.json`)

```json
{
  "version": 2,
  "money": 60,
  "level": 1,
  "xp": 0,
  "inventory": {"potion": 1},
  "owned_skins": ["classic"],
  "owned_weapons": ["katana_basic"],
  "equipped_skin": "classic",
  "equipped_weapon": "katana_basic",
  "owned_pets": [],
  "equipped_pet": "",
  "owned_houses": [],
  "active_house": "",
  "house_furniture": {},
  "house_guests": {},
  "party": [],
  "food_buff": {},
  "health_tier": 0,
  "energy_tier": 0,
  "opened_chests": [],
  "dungeon_best_wave": 0,
  "dungeon_best_floor": 0,
  "dungeon_clears": 0,
  "dungeon_best_time": 0.0,
  "total_kills": 0,
  "total_money_earned": 0,
  "settings": {"quality": "auto", "music": 0.7, "sfx": 0.85, "joystick": 1.0, "camera": 1.0, "lang": "es"}
}
```

Los guardados v1 se migran automáticamente (los campos nuevos toman su valor por defecto).

---

## 📊 Objetivos técnicos

| Objetivo | Cómo se cumple |
|---|---|
| APK ≤ 60 MB | Sin Gradle, solo arm64-v8a, modelos procedurales, texturas mínimas (iconos 192–512 px), OGG mono. El CI falla si el APK supera 60 000 000 bytes. |
| RAM ≤ 300 MB | Renderizador `mobile`, pocas luces dinámicas, partículas ligeras, escenas pequeñas, sin sombras en calidad Baja. |
| 30–60 FPS | Calidad Automática (elige Baja/Media/Alta según el dispositivo), `max_fps`, MSAA solo en Alta, sombras solo en Media/Alta. |
| Texturas ETC2/ASTC ≤ 1024 px | `textures/vram_compression/import_etc2_astc=true`; todos los PNG miden 192–512 px. |
| ≤ 5 000 triángulos por personaje | Gato, enemigos, mascotas, aliados y NPCs hechos con primitivas low-poly (esferas, cilindros, cajas y prismas de pocos segmentos). |
| Audio mono 44.1 kHz | `ffmpeg -ac 1 -ar 44100 -c:a libvorbis -q:a 4`. |
| Sin red | No hay peticiones HTTP en el juego; `permissions/internet=false`. |
| Táctil + área segura | Controles en pantalla con `TouchButton`/`VirtualJoystick` y HUD que respeta el área segura del dispositivo. |

---

## 🎨 Créditos y licencias

- **Código, diseño, modelos 3D, iconos SVG, música, SFX e ilustraciones conceptuales**: procedurales, creados para este proyecto (MIT).
- **Godot Engine 4.4** — MIT License.
- **Poppins** (Medium, SemiBold, Bold) — Indian Type Foundry, SIL Open Font License 1.1 (`assets/fonts/OFL-poppins.txt`).
- **Lilita One** — Juan Montoreano, SIL Open Font License 1.1 (`assets/fonts/OFL-lilitaone.txt`).

---

## 🗺️ Hoja de ruta (fuera del alcance de esta versión)

CatSoul 1.2 es una experiencia **local y offline**. El «multijugador» de esta versión es **cooperativo local offline con compañeros controlados por IA**; estas funciones **no** están implementadas y quedan documentadas como posibles ampliaciones futuras:

- Multijugador cooperativo o competitivo **en línea** (por red).
- Chat en línea entre jugadores.
- Casas de subastas e intercambio de objetos.
- Banco compartido entre cuentas.
- Pagos con USDT u otras criptomonedas.
- Pase VIP y compras dentro de la aplicación.
- Clasificaciones diarias, semanales y mensuales.
- Vehículos (coches).

Cualquier función en línea requeriría un backend propio y, por tanto, quedará en un proyecto separado; el cliente actual no incluye SDKs de red ni de pagos.
