#!/usr/bin/env python3
"""CatSoul — configura Godot 4.4 en CI con las rutas del SDK de Android, JDK y keystore.

Escribe las claves de exportación de Android dentro de
`~/.config/godot/editor_settings-4.4.tres` (bloque [resource]).
"""
import os


def main() -> None:
    home = os.environ.get("HOME", os.path.expanduser("~"))
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT") or "/usr/local/lib/android/sdk"
    java = os.environ.get("JAVA_HOME") or ""
    keystore = os.path.join(home, "debug.keystore")
    cfg_dir = os.path.join(home, ".config", "godot")
    os.makedirs(cfg_dir, exist_ok=True)
    path = os.path.join(cfg_dir, "editor_settings-4.4.tres")

    text = ""
    if os.path.exists(path):
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
    if "[resource]" not in text:
        text = '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n'

    keys = [
        "export/android/android_sdk_path",
        "export/android/java_sdk_path",
        "export/android/debug_keystore",
        "export/android/debug_keystore_user",
        "export/android/debug_keystore_pass",
    ]
    lines = []
    for ln in text.splitlines():
        s = ln.strip()
        if any(s.startswith(k + " ") or s.startswith(k + "=") for k in keys):
            continue
        lines.append(ln)
    if "[resource]" not in [l.strip() for l in lines]:
        lines += ["", "[resource]"]
    idx = [l.strip() for l in lines].index("[resource]")

    inserted = ['export/android/android_sdk_path = "%s"' % sdk.replace("\\", "/")]
    if java:
        inserted.append('export/android/java_sdk_path = "%s"' % java.replace("\\", "/"))
    inserted += [
        'export/android/debug_keystore = "%s"' % keystore.replace("\\", "/"),
        'export/android/debug_keystore_user = "androiddebugkey"',
        'export/android/debug_keystore_pass = "android"',
    ]
    lines[idx + 1:idx + 1] = inserted
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    print("EditorSettings actualizado:", path)
    print("  sdk =", sdk, "| java =", java or "(auto)", "| keystore =", keystore)


if __name__ == "__main__":
    main()
