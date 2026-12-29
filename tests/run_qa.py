#!/usr/bin/env python3
"""Ejecuta las regresiones Godot 4.8 en una copia aislada, con registros por prueba."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
FAILURE = re.compile(r"SCRIPT ERROR:|ERROR:|WARNING:|^FALLO|SCRIPT INVÁLIDO", re.M)
GROUPS = {
    "ia": ("ai_test", "species_ai_test", "dynamic_ai_test", "dynamic_ecosystem_test", "dynamic_defense_test", "defensive_retaliation_test", "retaliation_gameplay_test", "relations_ai_test", "ai_transition_stability_test", "ai_encounter_recovery_test"),
    "supervivencia": ("survival_vitals_test", "survival_integration_test", "arm_lifecycle_test", "survival_contact_regression_test", "injury_test"),
    "desarrollo": ("script_validation_test", "diagnostics_test", "dev_workbench_test"),
    "nucleo": ("core_stability_test", "relations_ai_test", "audit_regression_test"),
}


def execute(name, command, report, env, timeout):
    start = time.monotonic()
    try:
        result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                text=True, encoding="utf-8", errors="replace", env=env, timeout=timeout)
        output, code = result.stdout, result.returncode
        passed = code == 0 and not FAILURE.search(output)
    except subprocess.TimeoutExpired as exc:
        output = exc.stdout or b""
        if isinstance(output, bytes):
            output = output.decode("utf-8", "replace")
        output += "\nFALLO: tiempo límite excedido.\n"
        code, passed = -1, False
    except OSError as exc:
        output, code, passed = str(exc), -1, False
    (report / (name + ".log")).write_text(output, encoding="utf-8")
    record = {"name": name, "passed": passed, "exit_code": code, "seconds": round(time.monotonic() - start, 2)}
    print(f"{'OK' if passed else 'FALLO':5} {name} ({record['seconds']} s)", flush=True)
    return record


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--group", choices=("all", *GROUPS), default="all")
    parser.add_argument("--suite", action="append", help="Prueba concreta; se puede repetir")
    parser.add_argument("--jobs", type=int, choices=range(1, 5), default=1)
    parser.add_argument("--timeout", type=int, default=240)
    parser.add_argument("--list", action="store_true")
    args = parser.parse_args()
    manifest = (ROOT / "tests/run_all.ps1").read_text(encoding="utf-8")
    all_tests = re.findall(r'"([a-z_]+_test)"', manifest)
    if not all_tests or len(set(all_tests)) != len(all_tests):
        parser.error("Lista de regresiones inválida.")
    if args.list:
        print("\n".join(all_tests))
        return 0
    selected = args.suite or (all_tests if args.group == "all" else GROUPS[args.group])
    if any(name not in all_tests for name in selected) or len(set(selected)) != len(selected):
        parser.error("Prueba desconocida o duplicada; usa --list.")
    if args.timeout <= 0:
        parser.error("El tiempo límite debe ser positivo.")
    godot = shutil.which(args.godot)
    if not godot:
        parser.error("No se encontró Godot. Indica el ejecutable de consola con --godot.")
    godot = str(Path(godot).resolve())
    version = subprocess.check_output([godot, "--version"], text=True, timeout=30).strip()
    if not version.startswith("4.8."):
        parser.error(f"Se requiere Godot 4.8; encontrado {version}")
    report = ROOT / "test_reports" / ("qa_" + datetime.now().strftime("%Y%m%d_%H%M%S_%f"))
    report.mkdir(parents=True)
    records = []
    with tempfile.TemporaryDirectory(prefix="jurassic_qa_") as directory:
        temp = Path(directory)
        project = temp / "project"
        shutil.copytree(ROOT, project, ignore=shutil.ignore_patterns(".git", ".godot", "test_reports", "__pycache__"))
        def environment(name):
            env = os.environ.copy()
            for key in ("XDG_DATA_HOME", "XDG_CONFIG_HOME", "APPDATA", "LOCALAPPDATA"):
                location = temp / name / key
                location.mkdir(parents=True, exist_ok=True)
                env[key] = str(location)
            return env

        def run(name, command):
            return execute(name, command, report, environment(name), args.timeout)

        records.append(run("import", [godot, "--headless", "--editor", "--import", "--path", str(project), "--quit"]))
        records.append(run("static", [sys.executable, str(project / "tests/test_project.py")]))
        if records[0]["passed"]:
            def suite(name):
                return run(name, [godot, "--headless", "--fixed-fps", "60", "--path", str(project), "--script", f"res://tests/{name}.gd"])
            with ThreadPoolExecutor(max_workers=args.jobs) as pool:
                records.extend(pool.map(suite, selected))
        else:
            records.extend({"name": name, "passed": False, "exit_code": None, "skipped": True} for name in selected)
    passed = all(record["passed"] for record in records)
    summary = {"godot": version, "passed": passed, "checks": records}
    (report / "resumen.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Registros: {report}")
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
