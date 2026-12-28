#!/usr/bin/env python3
"""Inventario de recursos externos y comprobación de sus archivos de importación."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
FORMATS = {".glb", ".gltf", ".fbx", ".obj", ".blend", ".png", ".jpg", ".jpeg", ".webp",
           ".exr", ".hdr", ".svg", ".wav", ".ogg", ".mp3", ".ttf", ".otf"}
IGNORED = {".git", ".godot", "test_reports", "__pycache__"}


def digest(path):
    hasher = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            hasher.update(chunk)
    return hasher.hexdigest()


def scan(root):
    assets, issues = [], []
    for path in sorted(root.rglob("*")):
        rel = path.relative_to(root)
        if any(part in IGNORED for part in rel.parts) or not path.is_file():
            continue
        if path.suffix.lower() in FORMATS:
            imported = path.with_name(path.name + ".import")
            assets.append({"path": rel.as_posix(), "bytes": path.stat().st_size,
                           "sha256": digest(path), "import_metadata": imported.is_file()})
            if not path.stat().st_size:
                issues.append(f"Recurso vacío: {rel.as_posix()}")
            if not imported.is_file():
                issues.append(f"Pendiente importar: {rel.as_posix()}")
        if path.suffix == ".import":
            match = re.search(r'^source_file="res://([^"]+)"', path.read_text(encoding="utf-8"), re.M)
            if not match or not (root / match.group(1)).is_file():
                issues.append(f"Metadatos sin fuente válida: {rel.as_posix()}")
    duplicates = {}
    for item in assets:
        duplicates.setdefault(item["sha256"], []).append(item["path"])
    return {"assets": assets, "total_bytes": sum(item["bytes"] for item in assets),
            "duplicates": [paths for paths in duplicates.values() if len(paths) > 1],
            "issues": issues, "note": "No verifica licencias, escala, mallas, texturas ni rendimiento GPU."}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json", action="store_true", help="Inventario JSON para redirigir a un archivo")
    args = parser.parse_args()
    report = scan(ROOT)
    if args.json:
        print(json.dumps(report, ensure_ascii=False, indent=2))
    else:
        for asset in report["assets"]:
            print(f'{asset["bytes"]:>10} bytes | {asset["path"]}')
        print(f'{len(report["assets"])} recursos externos; {report["total_bytes"]} bytes')
        for paths in report["duplicates"]:
            print("Duplicados por contenido: " + ", ".join(paths))
        for issue in report["issues"]:
            print("REVISAR: " + issue)
        print(report["note"])
    return 1 if report["issues"] else 0


if __name__ == "__main__":
    sys.exit(main())
