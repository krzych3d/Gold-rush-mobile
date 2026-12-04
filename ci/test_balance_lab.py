import copy
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from balance_lab import ROOT, RULES, head_to_head, match_index, parse_rules, report_table, variant


class BalanceLabTest(unittest.TestCase):
    def setUp(self):
        self.base = (ROOT/RULES).read_text(encoding="utf-8")

    def test_patch_preserves_all_other_rules(self):
        edited, changes = variant(self.base, {"unit.carrier.cost": 130, "unit.scout.cost": 70, "race.goblins.speed": 1.15})
        before, after = parse_rules(self.base), parse_rules(edited)
        self.assertEqual({k for k in before if before[k] != after[k]}, set(changes))
        self.assertEqual(after["unit.carrier.cost"], 130)
        self.assertEqual(after["unit.scout.cost"], 70)
        self.assertEqual(after["race.goblins.speed"], 1.15)
        self.assertEqual((ROOT/RULES).read_text(encoding="utf-8"), self.base)

    def test_rejects_bad_names_types_bounds_and_noop(self):
        for changes in ({}, {"x": 1}, {"unit.carrier.cost": 140}, {"unit.carrier.cost": "130"},
                        {"unit.carrier.cost": 130.0}, {"unit.carrier.cost": 301},
                        {"unit.carrier.cost": True}, {"race.goblins.speed": float("nan")}):
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                variant(self.base, changes)

    def test_report_aligns_keys_not_input_order_and_rejects_mismatches(self):
        base = {"engine": "4.2.2", "mode": "full", "seeds": [17], "match_count": 2, "draws": 0, "timeouts": 0,
            "race_point_rates": [0.5]*4, "strategy_point_rates": {"guards": 0.5},
            "counters": {"guards": {"strategy": "carriers", "points_against": 0.25}}, "matches": [
                {"seed": 17, "race_a": 0, "race_b": 1, "strategy_a": "guards", "strategy_b": "carriers", "score_a": 1, "wave": 2},
                {"seed": 17, "race_a": 1, "race_b": 0, "strategy_a": "carriers", "strategy_b": "guards", "score_a": 1, "wave": 3},
            ]}
        changed = copy.deepcopy(base)
        changed["matches"].reverse()
        self.assertEqual(head_to_head(base, 0, 1), 0.5)
        with TemporaryDirectory() as d:
            output = Path(d)/"report.md"
            report_table(base, changed, {}, output, [0, 0])
            self.assertIn("0/2", output.read_text(encoding="utf-8"))
            self.assertIn("Krasnoludy vs Gobliny", output.read_text(encoding="utf-8"))
            self.assertTrue(output.with_suffix(".csv").exists())
            changed["matches"][0]["seed"] = 20
            with self.assertRaises(ValueError):
                report_table(base, changed, {}, output, [0, 0])
        base["matches"][1] = base["matches"][0]
        with self.assertRaises(ValueError):
            match_index(base)


if __name__ == "__main__":
    unittest.main()
