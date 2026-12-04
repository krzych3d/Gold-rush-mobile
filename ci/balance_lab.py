#!/usr/bin/env python3
"""Compare the shipping simulator against a temporary variant of balance_rules.gd."""
from __future__ import annotations

import argparse
import csv
import difflib
import hashlib
import json
import os
import re
import shutil
import statistics
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RULES = Path("scripts/balance_rules.gd")
RACES = ("Krasnoludy", "Gobliny", "Elfy", "Voidborn")
IMPORTS = ("project.godot", "main.tscn", "startup.tscn", "scripts", "assets", "config", "addons")
SCRIPT_ERRORS = re.compile(r"SCRIPT ERROR|Parse Error|Failed to load script|Cannot load script|Invalid (?:call|access)", re.I)
ROW = r"(?m)^(const {name} := )([^\r\n]+)$"


def controls():
    out = {}
    groups = (
        ("unit", ("scout", "carrier", "saboteur"), (
            ("cost", "COSTS", int, 25, 300), ("loot", "LOOTS", int, 5, 200),
            ("hp", "HP", float, 10, 300), ("speed", "SPEED", float, 0.04, 0.4))),
        ("defense", ("spikes", "snare", "turret"), (
            ("cost", "TRAP_COSTS", int, 25, 300), ("damage", "TRAP_DAMAGE", float, 1, 150))),
        ("race", ("dwarves", "goblins", "elves", "voidborn"), (
            ("health", "RACE_HEALTH", float, 0.7, 1.6), ("speed", "RACE_SPEED", float, 0.7, 1.6),
            ("loot", "RACE_CAPACITY", float, 0.7, 1.6))),
    )
    for family, members, knobs in groups:
        for i, member in enumerate(members):
            for name, constant, kind, low, high in knobs:
                out[f"{family}.{member}.{name}"] = (constant, i, kind, low, high)
    for name, constant, kind, low, high in (
        ("defense.guard.cost", "GUARD_COST", int, 25, 300),
        ("defense.guard.hp", "GUARD_HP", float, 25, 300),
        ("economy.interest_cap", "INTEREST_PRINCIPAL", int, 300, 1800),
        ("economy.pressure_start", "PRESSURE_START", int, 3, 10),
        ("economy.pressure_step", "PRESSURE_STEP", int, 25, 175),
        ("economy.ability_cost", "ABILITY_COST", int, 50, 250),
    ):
        out[name] = (constant, None, kind, low, high)
    return out


KNOBS = controls()


def parse_rules(source):
    parsed = {}
    for knob, (name, index, *_) in KNOBS.items():
        row = list(re.finditer(ROW.format(name=name), source))
        if len(row) != 1:
            raise ValueError(f"Oczekiwano dokładnie jednej deklaracji {name}")
        value = json.loads(row[0][2])
        parsed[knob] = value if index is None else value[index]
    return parsed


def variant(source, changes):
    if not isinstance(changes, dict) or not changes:
        raise ValueError("Wariant musi zawierać co najmniej jedną zmianę w obiekcie JSON.")
    old = parse_rules(source)
    applied = {}
    for key, value in changes.items():
        if key not in KNOBS:
            raise ValueError(f"Nieznany parametr: {key}. Użyj list.")
        name, index, kind, low, high = KNOBS[key]
        if (type(value) not in (int, float) or (kind is int and type(value) is not int)
                or not low <= value <= high):
            raise ValueError(f"{key}: wpisz {'liczbę całkowitą' if kind is int else 'liczbę'} {low}–{high}.")
        if value == old[key]:
            continue
        def replace(m):
            previous = json.loads(m[2])
            if index is not None:
                previous[index] = kind(value)
                return m[1] + json.dumps(previous)
            return m[1] + json.dumps(kind(value))
        source = re.sub(ROW.format(name=name), replace, source)
        applied[key] = (old[key], kind(value))
    if not applied:
        raise ValueError("Wariant nie zmienia żadnej wartości.")
    return source, applied


def copy_project(dest):
    for name in IMPORTS:
        path = ROOT / name
        if path.is_dir():
            shutil.copytree(path, dest / name, ignore=shutil.ignore_patterns("__pycache__", "*.uid"))
        else:
            shutil.copy2(path, dest / name)
    (dest / "ci").mkdir()
    shutil.copy2(ROOT / "ci/balance_tournament.gd", dest / "ci/balance_tournament.gd")


def run_logged(command, log, timeout, env):
    with log.open("w", encoding="utf-8") as handle:
        code = subprocess.run(command, stdout=handle, stderr=subprocess.STDOUT, timeout=timeout, env=env).returncode
    output = log.read_text(encoding="utf-8", errors="replace")
    if SCRIPT_ERRORS.search(output):
        raise ValueError(f"Błąd Godot. Zobacz {log}.")
    return code


def match_key(row):
    return tuple(row[k] for k in ("seed", "race_a", "strategy_a", "race_b", "strategy_b"))


def match_index(report):
    rows = report["matches"]
    index = {match_key(r): r for r in rows}
    if not rows or len(index) != len(rows) or len(rows) != report["match_count"]:
        raise ValueError("Raport pusty, niepełny albo z powtórzonymi identyfikatorami bitew.")
    return index


def head_to_head(report, race_a, race_b):
    scores = []
    for row in report["matches"]:
        if (row["race_a"], row["race_b"]) == (race_a, race_b):
            scores.append(row["score_a"])
        elif (row["race_b"], row["race_a"]) == (race_a, race_b):
            scores.append(1 - row["score_a"])
    return statistics.mean(scores) if scores else None


def report_table(base, candidate, changes, file, checks):
    left, right = match_index(base), match_index(candidate)
    if left.keys() != right.keys() or base["engine"] != candidate["engine"] or base["mode"] != candidate["mode"] or base["seeds"] != candidate["seeds"]:
        raise ValueError("Nieporównywalne zestawy: silnik, tryb lub pary/ziarna są różne.")
    flips = sum(left[k]["score_a"] != right[k]["score_a"] for k in left)
    side_rates = [statistics.mean(m["score_a"] for m in r["matches"]) for r in (base, candidate)]
    median_waves = [statistics.median(m["wave"] for m in r["matches"]) for r in (base, candidate)]
    lines = ["# Vault Wars: porównanie balansu", "",
             f"{len(left)} sparowanych bitew na wariant, ziarna: {', '.join(map(str, base['seeds']))}.",
             f"Godot: {base['engine']}; tryb: {base['mode']}.", "",
             "Progi turnieju (przed / po): " + " / ".join("OK" if code == 0 else "NIE" for code in checks) + ".", "",
             "Punkty: wygrana = 1, remis = ½, porażka = 0. To test botów, nie wynik prawdziwych graczy.", "",
             "## Zmienione parametry", ""]
    lines += [f"- `{k}`: {a} → {b}" for k, (a, b) in sorted(changes.items())]
    lines += ["", "## Wynik", "",
              f"- Bitew ze zmienionym wynikiem: **{flips}/{len(left)}**.",
              f"- Nierozstrzygnięte po limicie: **{base['timeouts']} → {candidate['timeouts']}** (nie uznawaj takiej próby za gotową do wdrożenia).",
              f"- Remisy bez przekroczenia limitu: **{base['draws']-base['timeouts']} → {candidate['draws']-candidate['timeouts']}**.",
              f"- Mediana liczby fal: **{median_waves[0]:g} → {median_waves[1]:g}**.",
              f"- Strona A zdobyła **{side_rates[0]:.1%} → {side_rates[1]:.1%}** punktów; odchylenie od 50% wskazuje możliwy efekt strony lub kolejności zakupów.",
              ""]
    if base["mode"] == "full":
        lines += ["| Rasa | Przed | Po | Zmiana |", "|---|---:|---:|---:|"]
        for race, a, b in zip(RACES, base["race_point_rates"], candidate["race_point_rates"]):
            lines.append(f"| {race} | {a:.2%} | {b:.2%} | {(b-a)*100:+.2f} p.p. |")
    lines += ["", "| Strategia | Przed | Po | Zmiana | Najgorsza para po zmianie |", "|---|---:|---:|---:|---|"]
    for k, a in base["strategy_point_rates"].items():
        b = candidate["strategy_point_rates"][k]
        counter = candidate["counters"][k]
        lines.append(f"| {k} | {a:.2%} | {b:.2%} | {(b-a)*100:+.2f} p.p. | {counter['strategy']} ({counter['points_against']:.1%}) |")
    if base["mode"] == "full":
        lines += ["", "| Rasa kontra rasa (punkty pierwszej) | Przed | Po | Zmiana |",
                  "|---|---:|---:|---:|"]
        for a in range(len(RACES)):
            for b in range(a + 1, len(RACES)):
                old, new = head_to_head(base, a, b), head_to_head(candidate, a, b)
                if old is not None and new is not None:
                    lines.append(f"| {RACES[a]} vs {RACES[b]} | {old:.2%} | {new:.2%} | {(new-old)*100:+.2f} p.p. |")
    else:
        lines += ["", "Tryb szybki zestawia tylko tę samą rasę z samą sobą; nie służy do porównań siły ras."]
    file.write_text("\n".join(lines)+"\n", encoding="utf-8")
    with file.with_suffix(".csv").open("w", encoding="utf-8-sig", newline="") as output:
        writer = csv.writer(output)
        writer.writerow(["seed", "race_a", "strategy_a", "race_b", "strategy_b", "score_a_before", "score_a_after",
                         "wave_before", "wave_after"])
        for k, a in left.items():
            b = right[k]
            writer.writerow([*k, a["score_a"], b["score_a"], a["wave"], b["wave"]])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("list", help="Pokaż aktualne parametry i dopuszczalne granice.")
    compare = sub.add_parser("compare", help="Uruchom wariant i punkt odniesienia, nie zapisując zmian w grze.")
    compare.add_argument("variant", type=Path)
    compare.add_argument("--out", type=Path, required=True, help="Nowy katalog wyników; nie nadpisuje istniejącego.")
    compare.add_argument("--godot", default="godot")
    compare.add_argument("--mode", choices=("quick", "full"), default="quick")
    compare.add_argument("--seeds", default="1701")
    args = parser.parse_args()
    source = (ROOT / RULES).read_text(encoding="utf-8")
    try:
        if args.command == "list":
            for key, value in parse_rules(source).items():
                print(f"{key:<26} {value:>6}     ({KNOBS[key][3]}–{KNOBS[key][4]})")
            return 0
        values = json.loads(args.variant.read_text(encoding="utf-8"))
        edited, changes = variant(source, values)
        seeds = [int(s) for s in args.seeds.split(",")]
        if not 1 <= len(seeds) <= 8 or len(set(seeds)) != len(seeds) or not all(0 <= s <= 2**31-1 for s in seeds):
            raise ValueError("Podaj do 8 różnych, nieujemnych ziaren, oddzielonych przecinkiem.")
        out = args.out.resolve()
        godot = shutil.which(args.godot)
        if not godot:
            raise ValueError(f"Nie znaleziono Godot: {args.godot}")
        out.mkdir(parents=True, exist_ok=False)
        patch = difflib.unified_diff(source.splitlines(keepends=True), edited.splitlines(keepends=True),
                                     fromfile=f"a/{RULES}", tofile=f"b/{RULES}")
        (out/"wariant.patch").write_text("".join(patch), encoding="utf-8")
        (out/"parametry.json").write_text(json.dumps({"rules_sha256": hashlib.sha256(source.encode()).hexdigest(),
            "changes": changes, "mode": args.mode, "seeds": seeds}, indent=2)+"\n", encoding="utf-8")
        reports = []
        checks = []
        with tempfile.TemporaryDirectory(prefix="vault-balance-") as directory:
            dest = Path(directory)
            copy_project(dest)
            env = dict(os.environ)
            for key in ("XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME"):
                safe = dest / ".isolated" / key
                safe.mkdir(parents=True)
                env[key] = str(safe)
            game = [godot, "--headless", "--path", str(dest)]
            print("Import kopii projektu...", flush=True)
            if run_logged(game+["--editor", "--import", "--quit"], out/"import.log", 300, env):
                raise ValueError(f"Import nie powiódł się. Zobacz {out/'import.log'}.")
            for label, rules in [("przed", source), ("po", edited)]:
                (dest/RULES).write_text(rules, encoding="utf-8")
                report = out/f"{label}.json"
                args_godot = [f"--seeds={','.join(map(str, seeds))}", f"--report={report}"]
                if args.mode == "full":
                    args_godot.append("--full")
                print(f"Turniej: {label} ({args.mode})...", flush=True)
                code = run_logged(game+["--script", "res://ci/balance_tournament.gd", "--", *args_godot],
                                  out/f"{label}.log", 1800, env)
                if code not in (0, 1) or not report.is_file():
                    raise ValueError(f"Brak pełnego raportu. Zobacz {out/f'{label}.log'}.")
                checks.append(code)
                reports.append(json.loads(report.read_text(encoding="utf-8")))
        report_table(*reports, changes, out/"porownanie.md", checks)
        print(f"Wyniki: {out/'porownanie.md'}")
        print("Progi turnieju (przed / po): " + " / ".join("OK" if code == 0 else "NIE" for code in checks))
        return 2 if any(checks) else 0
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        parser.exit(1, f"Błąd: {error}\n")


if __name__ == "__main__":
    raise SystemExit(main())
