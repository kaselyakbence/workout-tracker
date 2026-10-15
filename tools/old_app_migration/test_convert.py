"""Tests for convert.py on a tiny synthetic old-app database (never the real
backup). Run: python -m unittest discover tools/old_app_migration"""

import sqlite3
import unittest
from datetime import datetime, timedelta, timezone
from decimal import Decimal

from convert import ZONES, Options, convert, make_id, round_to

SCHEMA = """
create table categories (id integer primary key, category text);
create table exercises (id integer primary key, exercise text, type text, comment text);
create table exercisetocategory (id integer primary key, category_id int, exercise text,
  exercise_id int, type text);
create table workouts (id integer primary key, date text, time text, exercise_id int,
  exercise text, type text, comment text, routine_id int);
create table reps (id integer primary key, date_id int, weight real, rep int);
create table weight (id integer primary key, date_id int, weight text);
create table cardio (id integer primary key, date_id int, time text, distance text,
  heart text, calories text);
"""


def old_db() -> sqlite3.Connection:
    db = sqlite3.connect(":memory:")
    db.executescript(SCHEMA)
    db.executemany("insert into categories values (?, ?)", [(1, "Chest"), (2, "Back")])
    db.executemany(
        "insert into exercises values (?, ?, ?, null)",
        [(1, "Bench", "strength"), (2, "Pull Up", "strength"), (3, "Stairs", "cardio"),
         (4, "Weight", "weight"), (5, "Leg Press", "strength"), (6, "Unused", "strength")],
    )
    db.executemany(
        "insert into exercisetocategory values (null, ?, null, ?, null)", [(1, 1), (2, 2)]
    )
    db.executemany(
        "insert into workouts values (?, ?, ?, ?, null, ?, ?, null)",
        [
            (10, "2025-01-10", "18:00", 1, "strength", None),  # winter
            (11, "2025-07-10", "18:00", 1, "strength", "good"),  # summer
            (12, "2025-03-30", "02:30", 2, "strength", None),  # skipped hour
            (13, "2025-10-26", "02:30", 2, "strength", None),  # repeated hour
            (14, "2025-02-01", "09:00", 3, "cardio", None),
            (15, "2025-02-02", "08:00", 4, "weight", "12%"),
            (16, "2025-02-03", "08:00", 5, "strength", None),
        ],
    )
    db.executemany(
        "insert into reps values (null, ?, ?, ?)",
        [(10, 22.0, 8), (10, 22.47, 6), (11, 0.0, 10), (12, 0.0, 5), (13, 0.0, 6),
         (16, 10.0, 220)],
    )
    db.execute("insert into weight values (null, 15, '64.2')")
    return db


def run(**kw):
    opts = Options(zone=ZONES["cet"], **kw)
    now = datetime(2026, 10, 13, 12, tzinfo=timezone(timedelta(hours=2)))
    return convert(old_db(), opts, now)


class ConvertTest(unittest.TestCase):
    def entry(self, backup, old_id):
        return next(e for e in backup["entries"] if e["id"] == make_id("workouts", old_id))

    def test_rounds_to_nearest_quarter_kg(self):
        self.assertEqual(round_to(Decimal("10.19"), Decimal("0.25")), Decimal("10.25"))
        self.assertEqual(round_to(Decimal("10.08"), Decimal("0.25")), Decimal("10.00"))
        self.assertEqual(round_to(Decimal("10.125"), Decimal("0.25")), Decimal("10.25"))
        backup, _ = run()
        sets = self.entry(backup, 10)["sets"]
        self.assertEqual(sets, [{"reps": 8, "weightKg": 10}, {"reps": 6, "weightKg": 10.25}])

    def test_no_rounding_keeps_six_decimals(self):
        backup, _ = run(round_kg=None)
        self.assertEqual(self.entry(backup, 10)["sets"][0]["weightKg"], 9.979032)

    def test_offsets_follow_eu_summer_time(self):
        backup, report = run()
        self.assertEqual(self.entry(backup, 10)["performedAt"], "2025-01-10T18:00:00+01:00")
        self.assertEqual(self.entry(backup, 11)["performedAt"], "2025-07-10T18:00:00+02:00")
        self.assertEqual(self.entry(backup, 12)["performedAt"], "2025-03-30T03:30:00+02:00")
        self.assertEqual(self.entry(backup, 13)["performedAt"], "2025-10-26T02:30:00+02:00")
        self.assertEqual(len([n for n in report.notes if "clock change" in n]), 2)

    def test_never_weighted_exercises_become_reps_only(self):
        backup, _ = run()
        types = {e["name"]: e["type"] for e in backup["exercises"]}
        self.assertEqual(types["Pull Up"], "repsOnly")
        self.assertEqual(types["Bench"], "repsWeight")
        self.assertEqual(types["Unused"], "repsWeight")
        self.assertEqual(self.entry(backup, 12)["sets"], [{"reps": 5, "weightKg": None}])
        kept, _ = run(zero_weight_as_reps_only=False)
        self.assertEqual({e["name"]: e["type"] for e in kept["exercises"]}["Pull Up"], "repsWeight")

    def test_swap_fixes_reps_and_weight(self):
        backup, _ = run(swaps={("2025-02-03", "Leg Press")})
        self.assertEqual(self.entry(backup, 16)["sets"], [{"reps": 10, "weightKg": 99.75}])

    def test_cardio_and_weight_pseudo_exercise_are_not_exercises(self):
        backup, report = run()
        names = {e["name"] for e in backup["exercises"]}
        self.assertNotIn("Stairs", names)
        self.assertNotIn("Weight", names)
        self.assertEqual(len(backup["entries"]), 5)
        self.assertTrue(any("Stairs" in s for s in report.skipped))

    def test_body_weight_kept_in_kg_with_body_fat_from_comment(self):
        backup, _ = run()
        (m,) = backup["bodyMeasurements"]
        self.assertEqual((m["weightKg"], m["bodyFatPercent"], m["notes"]), (64.2, 12, None))
        self.assertEqual(m["measuredAt"], "2025-02-02T08:00:00+01:00")

    def test_categories_notes_and_stable_ids(self):
        a, _ = run()
        b, _ = run()
        self.assertEqual(a, b)
        bench = next(e for e in a["exercises"] if e["name"] == "Bench")
        self.assertEqual(bench["categoryId"], make_id("categories", 1))
        self.assertEqual(self.entry(a, 11)["notes"], "good")
        self.assertEqual(len(a["categories"]), 2)


if __name__ == "__main__":
    unittest.main()
