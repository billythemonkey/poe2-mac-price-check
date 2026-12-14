#!/usr/bin/env python3
"""Price check a Path of Exile 2 item copied in game with Ctrl+C (also on the Mac client).

Usage: python3 price.py        (reads the clipboard)
       python3 price.py -      (reads the item text from stdin)
"""
import json
import re
import statistics
import subprocess
import sys
import urllib.error
import urllib.request
from collections import Counter
from pathlib import Path

API = "https://www.pathofexile.com/api/trade2"
UA = "poe2-mac-price-check/0.1"
CACHE = Path(__file__).parent / ".cache"
RELAX = 0.9  # search mods from 90% of the item's value, so similar items count
NUM = r"[+-]?\d+(?:\.\d+)?"


class Fail(Exception):
    """An error the user can act on. `key` lets the app show it in the user's language."""
    def __init__(self, key, text, **info):
        super().__init__(text)
        self.key, self.info = key, info


def api(path, body=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(API + path, data=data,
                                 headers={"User-Agent": UA, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        if e.code == 429:
            wait = e.headers.get("Retry-After", "?")
            raise Fail("rate_limit", f"Trade API rate limit: wait {wait} s.", wait=wait)
        raise Fail("api_error", f"Trade API error ({e.code}): {e.read().decode()[:300]}", code=str(e.code))
    except OSError as e:  # no internet, DNS, timeout
        raise Fail("network", f"Can't reach pathofexile.com: {e}")


def data(name):
    # shortcut: the cache never expires; delete .cache/ after a patch adds new mods or bases
    f = CACHE / f"{name}.json"
    if not f.exists():
        CACHE.mkdir(exist_ok=True)
        f.write_text(json.dumps(api(f"/data/{name}")))
    return json.loads(f.read_text())["result"]


def stat_index(groups):
    return {(g["id"], e["text"].lower()): e["id"] for g in groups for e in g["entries"]}


def current_league():
    leagues = [l["id"] for l in api("/data/leagues")["result"] if l["realm"] == "poe2"]
    challenge = [l for l in leagues if l not in ("Standard", "Hardcore") and not l.startswith("HC ")]
    return (challenge or leagues)[0]


def parse_mod(line, stats, section="explicit"):
    line = re.sub(r"\[(?:[^|\]]*\|)?([^\]]*)\]", r"\1", line)  # [Tag|Text] markup -> Text
    line = re.sub(r"\(-?[\d.]+-[\d.]+\)", "", line)  # advanced copy tier ranges: 46(36-52) -> 46
    m = re.match(r"(.*?)(?: \((\w+)\))?$", line.strip())
    text, tag = m.group(1), m.group(2) or section
    if tag == "rune":  # socketed runes come out of the item, so they don't set its price
        return None
    nums = [float(n) for n in re.findall(NUM, text)]
    if not nums:
        return None
    template = re.sub(NUM, "#", text).lower()
    # shortcut: "reduced" mods that the site lists as negative "increased" are not matched
    stat = stats.get((tag, template)) or stats.get(("explicit", template))
    return {"id": stat, "text": text, "value": sum(nums) / len(nums)} if stat else None


def parse(text, stats, bases):
    blocks = [b.strip().splitlines() for b in text.replace("\r", "").split("--------")]
    head = blocks[0]
    fields = dict(l.split(": ", 1) for l in head if ": " in l)
    names = [l for l in head if ": " not in l]
    if not names or "Rarity" not in fields:
        raise Fail("not_an_item", "The clipboard has no PoE2 item. Hover an item in game and press Ctrl+C (^C).")
    item = {"rarity": fields.get("Rarity"), "name": None, "type": names[-1], "mods": []}
    if len(names) >= 2:
        item["name"] = names[0]
    elif item["rarity"] == "Magic":  # magic names wrap the base: "Sapphire Ring of the Whale"
        item["type"] = max((b for b in bases if b in names[0]), key=len, default=names[0])
    if item["rarity"] in ("Rare", "Magic"):
        section = "explicit"
        for line in (l for b in blocks[1:] for l in b):
            if line.startswith("{"):  # advanced copy header: { Implicit Modifier }, { Fractured Prefix ... }
                section = next((t for t in ("implicit", "fractured", "desecrated", "crafted")
                                if t in line.lower()), "explicit")
            elif m := parse_mod(line, stats, section):
                item["mods"].append(m)
    return item


def query(item, need=None):
    q = {"status": {"option": "online"}, "type": item["type"]}
    if item["rarity"] == "Unique" and item["name"]:
        q["name"] = item["name"]
    if item["mods"]:
        filters = [{"id": m["id"], **({"value": {"min": round(m["value"] * RELAX, 1)}} if m["value"] > 0 else {})}
                   for m in item["mods"]]
        group = {"type": "and"} if need is None else {"type": "count", "value": {"min": need}}
        q["stats"] = [{**group, "filters": filters}]
    return {"query": q, "sort": {"price": "asc"}}


def search(item, league):
    path = "/search/poe2/" + urllib.request.quote(league)
    res, need = api(path, query(item)), len(item["mods"])
    # nothing with every mod? one wider search with half of them. Stepping down one mod at a time
    # cost up to 6 searches per item and hit the 15-per-minute limit after two or three items.
    if res["total"] == 0 and need > 1:
        need = (need + 1) // 2
        res = api(path, query(item, need))
    return res, need


def currencies(codes):
    """Name and local icon file for each currency code ("exalted" -> Exalted Orb + png)."""
    entries = {e["id"]: e for g in data("static") for e in g["entries"]}
    out = {}
    for code in codes:
        e = entries.get(code, {})
        out[code] = {"name": e.get("text", code), "icon": None}
        if not e.get("image"):
            continue
        f = CACHE / "icons" / f"{code}.png"
        if not f.exists():
            url = e["image"] if e["image"].startswith("http") else "https://web.poecdn.com" + e["image"]
            try:
                with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": UA}), timeout=10) as r:
                    f.parent.mkdir(parents=True, exist_ok=True)
                    f.write_bytes(r.read())
            except OSError:
                continue  # no icon is fine, the name still shows
        out[code]["icon"] = str(f)
    return out


def price_check(text):
    stats = stat_index(data("stats"))
    bases = [e["type"] for g in data("items") for e in g["entries"] if "name" not in e]
    item = parse(text, stats, bases)
    league = current_league()
    res, need = search(item, league)
    prices = []
    if res["result"]:
        ids = ",".join(res["result"][:10])
        listings = api(f"/fetch/{ids}?query={res['id']}&realm=poe2")["result"]
        prices = [l["listing"]["price"] for l in listings if l and l["listing"].get("price")]
    median = None
    if prices:
        cur = Counter(p["currency"] for p in prices).most_common(1)[0][0]
        median = {"amount": statistics.median(p["amount"] for p in prices if p["currency"] == cur), "currency": cur}
    return {
        "item": {k: item[k] for k in ("name", "type", "rarity")},
        "league": league,
        "mods": [{"text": m["text"], "min": round(m["value"] * RELAX, 1) if m["value"] > 0 else None}
                 for m in item["mods"]],
        "matched": need, "total": res["total"],
        "prices": [{"amount": p["amount"], "currency": p["currency"]} for p in prices],
        "median": median,
        "currencies": currencies({p["currency"] for p in prices}),
    }


def print_text(r):
    it = r["item"]
    print(f"{it['name'] or ''} {it['type']} ({it['rarity']}) · league {r['league']}".strip())
    for m in r["mods"]:
        print(f"  ≥ {m['min']:g}  {m['text']}" if m["min"] else f"  {m['text']}")
    if r["mods"] and r["matched"] < len(r["mods"]):
        print(f"No listing has every mod; showing items with {r['matched']} of {len(r['mods'])}.")
    if not r["prices"]:
        return print("No listings.")
    print(f"{r['total']} listings. Cheapest:")
    for p in r["prices"]:
        print(f"  {p['amount']:g} {r['currencies'][p['currency']]['name']}")
    m = r["median"]
    print(f"Median of the {len(r['prices'])} cheapest: {m['amount']:g} {r['currencies'][m['currency']]['name']}")


def main():
    text = sys.stdin.read() if "-" in sys.argv[1:] else subprocess.run(
        ["pbpaste"], capture_output=True, text=True).stdout
    as_json = "--json" in sys.argv[1:]
    try:
        result = price_check(text)
    except Fail as e:
        if as_json:  # the app translates the key; message is the English fallback
            print(json.dumps({"error": e.key, "message": str(e), **e.info}))
        sys.exit(1 if as_json else str(e))
    print(json.dumps(result)) if as_json else print_text(result)


if __name__ == "__main__":
    main()
