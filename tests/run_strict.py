#!/usr/bin/env python3
"""Auditoría de advertencias GDScript, en una copia temporal aislada."""
import argparse
import datetime
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent.parent
# Categorías habilitadas en Godot 4.8 de esta versión del proyecto.
# Elevar a error, sin suprimir ninguna y sin tocar project.godot original.
WARNINGS = (
    "unassigned_variable",
    "unassigned_variable_op_assign",
    "unused_variable",
    "unused_local_constant",
    "unused_private_class_variable",
    "unused_parameter",
    "unused_signal",
    "shadowed_variable",
    "shadowed_variable_base_class",
    "shadowed_global_identifier",
    "unreachable_code",
    "unreachable_pattern",
    "standalone_expression",
    "standalone_ternary",
    "incompatible_ternary",
    "unsafe_void_return",
    "static_called_on_instance",
    "missing_tool",
    "redundant_static_unload",
    "redundant_await",
    "assert_always_true",
    "assert_always_false",
    "integer_division",
    "narrowing_conversion",
    "int_as_enum_without_cast",
    "int_as_enum_without_match",
    "enum_variable_without_default",
    "empty_file",
    "deprecated_keyword",
    "confusable_identifier",
    "confusable_local_declaration",
    "confusable_local_usage",
    "confusable_capture_reassignment",
    "confusable_temporary_modification",
    "inference_on_variant",
    "native_method_override",
    "get_node_default_without_onready",
    "onready_with_export",
    "onready_with_cast",
    "property_used_as_function",
    "constant_used_as_function",
    "function_used_as_property",
)
FAILURE = re.compile(r"SCRIPT ERROR:|ERROR:|WARNING:|^FALLO|SCRIPT INVÁLIDO", re.MULTILINE)


def run(label, command, report, env):
    completed = subprocess.run(command, capture_output=True, text=True,
                               encoding="utf-8", errors="replace",
                               timeout=180, env=env)
    output = completed.stdout + completed.stderr
    (report / f"{label}.log").write_text(output, encoding="utf-8")
    print(output, end="")
    return completed.returncode == 0 and not FAILURE.search(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot", help="Ejecutable Godot 4.8")
    args = parser.parse_args()
    executable = shutil.which(args.godot)
    if not executable:
        parser.error("No se encontró el ejecutable Godot.")
    version = subprocess.check_output([executable, "--version"], text=True).strip()
    if not version.startswith("4.8."):
        parser.error(f"Se requiere Godot 4.8; encontrado {version}.")
    report = ROOT / "test_reports" / ("strict_" + datetime.datetime.now().strftime("%Y%m%d_%H%M%S_%f"))
    report.mkdir(parents=True)
    with tempfile.TemporaryDirectory(prefix="jurassic_strict_") as directory:
        temporary = Path(directory)
        project = temporary / "project"
        shutil.copytree(ROOT, project, ignore=shutil.ignore_patterns(".godot", ".git", "__pycache__", "test_reports"))
        config = project / "project.godot"
        lines = config.read_text(encoding="utf-8").splitlines()
        # Retirar solo las claves conocidas y añadirlas en la sección correcta.
        keys = {f"gdscript/warnings/{warning}" for warning in WARNINGS}
        lines = [line for line in lines if line.split("=", 1)[0] not in keys]
        if "[debug]" not in lines:
            lines.extend(["", "[debug]"])
        index = lines.index("[debug]") + 1
        lines[index:index] = [f"gdscript/warnings/{warning}=2" for warning in WARNINGS]
        config.write_text("\n".join(lines) + "\n", encoding="utf-8")
        environment = os.environ.copy()
        for key, value in (("XDG_DATA_HOME", temporary / "data"), ("XDG_CONFIG_HOME", temporary / "config"),
                           ("APPDATA", temporary / "appdata"), ("LOCALAPPDATA", temporary / "localappdata")):
            value.mkdir()
            environment[key] = str(value)
        common = [executable, "--headless", "--path", str(project)]
        print(f"Godot: {version}; categorías estrictas: {len(WARNINGS)}")
        imported = run("import", common + ["--editor", "--import", "--quit"], report, environment)
        validated = imported and run("scripts", common + ["--script", "res://tests/script_validation_test.gd"], report, environment)
        summary = f"Importación: {imported}; validación: {validated}; categorías: {len(WARNINGS)}"
        (report / "resumen.txt").write_text(summary + "\n", encoding="utf-8")
        print(summary)
        print(f"Registros: {report}")
        return 0 if validated else 1


if __name__ == "__main__":
    raise SystemExit(main())
