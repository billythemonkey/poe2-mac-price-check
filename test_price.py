import unittest

from price import Fail, parse, query

STATS = {
    ("explicit", "# to maximum life"): "explicit.life",
    ("explicit", "#% to cold resistance"): "explicit.cold",
    ("implicit", "#% to cold resistance"): "implicit.cold",
    ("explicit", "adds # to # fire damage"): "explicit.fire",
}
BASES = ["Ring", "Sapphire Ring"]

RARE = """Item Class: Rings
Rarity: Rare
Vortex Loop
Sapphire Ring
--------
Requires: Level 40
--------
Item Level: 45
--------
+18% to [Resistances|Cold Resistance] (implicit)
--------
+45 to maximum Life
Adds 4 to 10 Fire Damage
+12% to Unknown Thing
"""


class ParseTest(unittest.TestCase):
    def test_rare(self):
        item = parse(RARE, STATS, BASES)
        self.assertEqual((item["name"], item["type"]), ("Vortex Loop", "Sapphire Ring"))
        self.assertEqual([(m["id"], m["value"]) for m in item["mods"]],
                         [("implicit.cold", 18), ("explicit.life", 45), ("explicit.fire", 7)])

    def test_advanced_copy_with_ranges_and_headers(self):
        text = ("Rarity: Rare\nRift Hunger\nRing\n--------\n14% to Cold Resistance (rune)\n--------\n"
                "{ Implicit Modifier }\n+18(15-20)% to Cold Resistance\n--------\n"
                "{ Fractured Prefix Modifier \"Crackling\" (Tier: 7) }\nAdds 2(1-2) to 46(36-52) Fire Damage\n"
                "{ Prefix Modifier \"Hale\" }\n+45(40-49) to maximum Life")
        stats = {**STATS, ("fractured", "adds # to # fire damage"): "fractured.fire"}
        self.assertEqual([(m["id"], m["value"]) for m in parse(text, stats, BASES)["mods"]],
                         [("implicit.cold", 18), ("fractured.fire", 24), ("explicit.life", 45)])

    def test_magic_base_inside_name(self):
        item = parse("Rarity: Magic\nSapphire Ring of the Whale\n--------\n+45 to maximum Life", STATS, BASES)
        self.assertEqual(item["type"], "Sapphire Ring")

    def test_unique_searches_by_name_without_mods(self):
        item = parse("Rarity: Unique\nAndvarius\nGold Ring\n--------\n+45 to maximum Life", STATS, BASES)
        q = query(item)["query"]
        self.assertEqual((q["name"], q["type"]), ("Andvarius", "Gold Ring"))
        self.assertNotIn("stats", q)

    def test_relaxed_and_count_query(self):
        item = parse(RARE, STATS, BASES)
        self.assertEqual(query(item)["query"]["stats"][0]["filters"][1]["value"]["min"], 40.5)
        self.assertEqual(query(item, 2)["query"]["stats"][0]["type"], "count")

    def test_not_an_item_has_a_key_for_translation(self):
        with self.assertRaises(Fail) as e:
            parse("hello", STATS, BASES)
        self.assertEqual(e.exception.key, "not_an_item")


if __name__ == "__main__":
    unittest.main()
