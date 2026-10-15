"""Convert the old app's backup (a SQLite file, see docs/OLD_APP_MIGRATION.md)
into this app's backup format (docs/EXPORT_FORMAT.md, schemaVersion 1).

    python tools/old_app_migration/convert.py workoutlog.bak \
        --output build/old-app-migration.json \
        --swap "2025-01-12:Incline Leg Press"

Standard library only. The input is opened read-only. Ids are uuid5 values
derived from the old table and id, so re-running gives the same file and
importing it twice adds nothing the second time.

The output holds personal health data: keep it out of git (build/ is
ignored) and delete it once imported.
"""

from __future__ import annotations

import argparse
import json
import sqlite3
import sys
import uuid
from collections import defaultdict
from dataclasses import dataclass, field
from datetime import date, datetime, time, timedelta, timezone
from decimal import ROUND_HALF_UP, Decimal
from pathlib import Path

LB_TO_KG = Decimal("0.45359237")
NAMESPACE = uuid.UUID("3f6c2a1e-8b1d-4c55-9a0e-6d1f2b7c9e40")


# --- Time ------------------------------------------------------------------


def _last_sunday(year: int, month: int) -> date:
    d = date(year, month + 1, 1) - timedelta(days=1)
    return d - timedelta(days=(d.weekday() + 1) % 7)


@dataclass(frozen=True)
class EuZone:
    """A European zone: standard offset plus EU summer time (+1 h from the
    last Sunday of March to the last Sunday of October, switching at 01:00
    UTC). The rule has been unchanged since 1996."""

    standard_minutes: int

    def _summer_utc(self, year: int) -> tuple[datetime, datetime]:
        start = datetime.combine(_last_sunday(year, 3), time(1), timezone.utc)
        end = datetime.combine(_last_sunday(year, 10), time(1), timezone.utc)
        return start, end

    def offset_at_utc(self, instant: datetime) -> int:
        start, end = self._summer_utc(instant.year)
        summer = start <= instant < end
        return self.standard_minutes + (60 if summer else 0)

    def localize(self, wall: datetime) -> tuple[datetime, str | None]:
        """The aware time for a local wall-clock time, and a note when the
        wall time was skipped (spring forward) or repeated (fall back)."""
        candidates = []
        for minutes in (self.standard_minutes, self.standard_minutes + 60):
            tz = timezone(timedelta(minutes=minutes))
            aware = wall.replace(tzinfo=tz)
            if self.offset_at_utc(aware.astimezone(timezone.utc)) == minutes:
                candidates.append(aware)
        if len(candidates) == 1:
            return candidates[0], None
        if len(candidates) == 2:
            # Repeated hour: take the first occurrence (summer time).
            return max(candidates, key=lambda a: a.utcoffset()), "ambiguous"
        # Skipped hour: the clock jumped forward; move the time with it.
        tz = timezone(timedelta(minutes=self.standard_minutes + 60))
        return (wall + timedelta(hours=1)).replace(tzinfo=tz), "skipped"


ZONES = {"cet": EuZone(60), "wet": EuZone(0), "eet": EuZone(120)}


def iso(dt: datetime) -> str:
    return dt.isoformat(timespec="seconds")


# --- Numbers ---------------------------------------------------------------


def round_to(value: Decimal, step: Decimal) -> Decimal:
    return (value / step).quantize(Decimal(1), rounding=ROUND_HALF_UP) * step


def json_number(value: Decimal) -> int | float:
    value = value.normalize()
    return int(value) if value == value.to_integral_value() else float(value)


def to_kg(value: float, unit: str, step: Decimal | None) -> Decimal:
    raw = Decimal(repr(value))
    kg = raw * LB_TO_KG if unit == "lb" else raw
    return round_to(kg, step) if step else kg.quantize(Decimal("0.000001"))


def parse_percent(text: str | None) -> int | None:
    """Body fat was typed into the old app's comment field ("12%")."""
    if not text:
        return None
    digits = text.strip().rstrip("%").strip().replace(",", ".")
    try:
        number = Decimal(digits)
    except ArithmeticError:
        return None
    if not 0 <= number <= 100:
        return None
    return int(number.quantize(Decimal(1), rounding=ROUND_HALF_UP))


# --- Conversion ------------------------------------------------------------


def make_id(table: str, old_id: int) -> str:
    return str(uuid.uuid5(NAMESPACE, f"{table}:{old_id}"))


@dataclass
class Report:
    counts: dict[str, int] = field(default_factory=dict)
    skipped: list[str] = field(default_factory=list)
    notes: list[str] = field(default_factory=list)


@dataclass
class Options:
    zone: EuZone
    lift_unit: str = "lb"
    body_unit: str = "kg"
    round_kg: Decimal | None = Decimal("0.25")
    swaps: set[tuple[str, str]] = field(default_factory=set)
    zero_weight_as_reps_only: bool = True


def convert(db: sqlite3.Connection, opts: Options, now: datetime):
    q = db.execute
    report = Report()

    exercises = {
        r[0]: {"name": r[1].strip(), "type": r[2]}
        for r in q("select id, exercise, type from exercises")
    }
    category_of = {
        r[0]: r[1] for r in q("select exercise_id, category_id from exercisetocategory")
    }
    workouts = q(
        "select id, date, time, exercise_id, type, comment from workouts "
        "order by date, time, id"
    ).fetchall()
    sets_by_workout = defaultdict(list)
    for workout_id, weight, reps in q(
        "select date_id, weight, rep from reps order by date_id, id"
    ):
        sets_by_workout[workout_id].append((reps, weight))

    # Times.
    performed = {}
    for wid, d, t, *_ in workouts:
        wall = datetime.fromisoformat(f"{d}T{t}")
        aware, note = opts.zone.localize(wall)
        performed[wid] = aware
        if note:
            report.notes.append(f"{d} {t}: local time {note} by the clock change")

    # Exercise types: strength exercises only ever logged at 0 weight become
    # reps-only (when asked).
    logged_max = defaultdict(lambda: None)
    for wid, _, _, ex_id, wtype, _ in workouts:
        if wtype != "strength":
            continue
        for _, weight in sets_by_workout[wid]:
            prev = logged_max[ex_id]
            logged_max[ex_id] = weight if prev is None else max(prev, weight)
    new_type = {}
    for ex_id, ex in exercises.items():
        if ex["type"] != "strength":
            continue
        reps_only = opts.zero_weight_as_reps_only and logged_max[ex_id] == 0
        new_type[ex_id] = "repsOnly" if reps_only else "repsWeight"
        if reps_only:
            report.notes.append(f"{ex['name']}: reps only (never logged with weight)")

    for ex_id, ex in exercises.items():
        if ex["type"] == "cardio":
            n = sum(1 for w in workouts if w[3] == ex_id)
            report.skipped.append(
                f"{ex['name']}: cardio exercise and its {n} sessions (no duration type yet)"
            )

    # createdAt: the first time the item was used, else the first workout.
    first_seen = performed[workouts[0][0]] if workouts else now
    first_use = {}
    for wid, _, _, ex_id, *_ in workouts:
        first_use.setdefault(ex_id, performed[wid])

    used_categories = defaultdict(list)
    out_exercises = []
    for ex_id in sorted(new_type):
        ex = exercises[ex_id]
        cat = category_of.get(ex_id)
        created = first_use.get(ex_id, first_seen)
        if cat is not None:
            used_categories[cat].append(created)
        out_exercises.append(
            {
                "id": make_id("exercises", ex_id),
                "name": ex["name"],
                "type": new_type[ex_id],
                "categoryId": make_id("categories", cat) if cat is not None else None,
                "hidden": False,
                "createdAt": iso(created),
            }
        )

    out_categories = [
        {
            "id": make_id("categories", cid),
            "name": name.strip(),
            "hidden": False,
            "createdAt": iso(min(used_categories.get(cid) or [first_seen])),
        }
        for cid, name in q("select id, category from categories order by id")
    ]

    out_entries = []
    set_count = 0
    rounding = {"changed": 0, "max_diff_kg": Decimal(0)}
    for wid, d, _, ex_id, wtype, comment in workouts:
        if wtype != "strength":
            continue
        ex = exercises[ex_id]
        swap = (d, ex["name"]) in opts.swaps
        sets = []
        for reps, weight in sets_by_workout[wid]:
            if swap:
                reps, weight = int(weight), float(reps)
            if new_type[ex_id] == "repsOnly":
                kg = None
            else:
                kg = to_kg(weight, opts.lift_unit, opts.round_kg)
                exact = to_kg(weight, opts.lift_unit, None)
                if kg != exact:
                    rounding["changed"] += 1
                    rounding["max_diff_kg"] = max(rounding["max_diff_kg"], abs(kg - exact))
            sets.append({"reps": int(reps), "weightKg": None if kg is None else json_number(kg)})
        if swap:
            report.notes.append(f"{d} {ex['name']}: reps and weight swapped back")
        set_count += len(sets)
        out_entries.append(
            {
                "id": make_id("workouts", wid),
                "exerciseId": make_id("exercises", ex_id),
                "performedAt": iso(performed[wid]),
                "finishedAt": iso(performed[wid]),
                "notes": comment.strip() if comment and comment.strip() else None,
                "sets": sets,
            }
        )

    out_body = []
    for wid, weight_text in q(
        "select w.date_id, w.weight from weight w join workouts o on o.id = w.date_id "
        "order by o.date, o.time"
    ):
        comment = next(w[5] for w in workouts if w[0] == wid)
        kg = to_kg(float(weight_text), opts.body_unit, None)
        fat = parse_percent(comment)
        out_body.append(
            {
                "id": make_id("weight", wid),
                "measuredAt": iso(performed[wid]),
                "weightKg": json_number(kg),
                "bodyFatPercent": fat,
                "notes": None if fat is not None or not comment else comment,
                "values": [],
            }
        )

    backup = {
        "format": "workoutlog-backup",
        "schemaVersion": 1,
        "exportedAt": iso(now),
        "app": {"name": "old-app-migration", "version": "1"},
        "categories": out_categories,
        "exercises": out_exercises,
        "entries": out_entries,
        "bodyMeasurements": out_body,
    }
    report.counts = {
        "categories": len(out_categories),
        "exercises": len(out_exercises),
        "entries": len(out_entries),
        "sets": set_count,
        "bodyMeasurements": len(out_body),
        "weights rounded": rounding["changed"],
    }
    if rounding["changed"]:
        report.notes.append(
            f"largest rounding change: {json_number(rounding['max_diff_kg'].quantize(Decimal('0.001')))} kg"
        )
    return backup, report


def day_summary(backup: dict, day: str) -> str:
    entries = [e for e in backup["entries"] if e["performedAt"].startswith(day)]
    sets = [s for e in entries for s in e["sets"]]
    reps = sum(s["reps"] for s in sets)
    volume = sum(s["reps"] * (s["weightKg"] or 0) for s in sets)
    return f"{day}: {len(entries)} entries, {len(sets)} sets, {reps} reps, {volume:.1f} kg lifted"


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    p.add_argument("input", type=Path)
    p.add_argument("--output", type=Path, default=Path("build/old-app-migration.json"))
    p.add_argument("--zone", choices=sorted(ZONES), default="cet")
    p.add_argument("--lift-unit", choices=["lb", "kg"], default="lb")
    p.add_argument("--body-unit", choices=["lb", "kg"], default="kg")
    p.add_argument("--round-kg", type=Decimal, default=Decimal("0.25"),
                   help="round lift weights to this step in kg (0 = no rounding)")
    p.add_argument("--swap", action="append", default=[], metavar="DATE:EXERCISE",
                   help="sessions logged with reps and weight swapped")
    p.add_argument("--keep-zero-weight-exercises", action="store_true",
                   help="keep never-weighted exercises as reps & weight")
    p.add_argument("--summary-day", action="append", default=[], metavar="YYYY-MM-DD")
    args = p.parse_args(argv)

    opts = Options(
        zone=ZONES[args.zone],
        lift_unit=args.lift_unit,
        body_unit=args.body_unit,
        round_kg=args.round_kg or None,
        swaps={tuple(s.split(":", 1)) for s in args.swap},
        zero_weight_as_reps_only=not args.keep_zero_weight_exercises,
    )
    db = sqlite3.connect(f"file:{args.input.as_posix()}?mode=ro", uri=True)
    utc_now = datetime.now(timezone.utc)
    now = utc_now.astimezone(timezone(timedelta(minutes=opts.zone.offset_at_utc(utc_now))))
    backup, report = convert(db, opts, now)
    db.close()

    unmatched = opts.swaps - {
        (e["performedAt"][:10], next(x["name"] for x in backup["exercises"] if x["id"] == e["exerciseId"]))
        for e in backup["entries"]
    }
    if unmatched:
        print(f"error: --swap matched no session: {sorted(unmatched)}", file=sys.stderr)
        return 1

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(backup, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"Wrote {args.output}")
    for k, v in report.counts.items():
        print(f"  {k}: {v}")
    for day in args.summary_day:
        print("  " + day_summary(backup, day))
    for s in report.skipped:
        print(f"  skipped: {s}")
    for n in report.notes:
        print(f"  note: {n}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
