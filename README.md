# PoE2 Mac Price Check

A small price checker for **Path of Exile 2 on the Mac client**. Hover an item in game, press **Ctrl+C** (`^C`, the Control key, not Cmd), and a window appears next to the cursor with what similar items sell for on the official trade site.

The popular overlays for Windows run on Overwolf and don't work on macOS, and the in-game price check often finds nothing for rare items because it searches for exact mod values. This tool searches for *similar* items instead (see [How the search works](#how-the-search-works)).

```
 ┌──────────────────────────────────────┐
 │ Rift Hunger                          │
 │ Charred Shortsword                   │
 │ ──────────────────────────────────── │
 │ (icon) 1 Exalted Orb                 │
 │ median of the 10 cheapest listings   │
 │ (icon) 1   (icon) 2   (icon) 1 ×8    │
 │ ──────────────────────────────────── │
 │ No exact match: items with 4 of 7    │
 │ ≥ 21.6  Adds 2 to 46 Lightning Damage│
 │ ...                                  │
 │ 11 listings · <current league>       │
 └──────────────────────────────────────┘
```

Available in **English, Português, Español, Français, Deutsch, Русский, 한국어 and 简体中文**. It follows your Mac's language, and you can pick another from the menu bar.

## Requirements

- macOS 13 (Ventura) or newer
- Apple's Command Line Tools, which provide `swiftc` and `python3`. Install them once with:
  ```sh
  xcode-select --install
  ```
- No Python packages, no Accessibility permission, no account or API key. The trade site's public API needs none.

## Install

1. **Download** the code, either with git:
   ```sh
   git clone https://github.com/billythemonkey/poe2-mac-price-check.git
   cd poe2-mac-price-check
   ```
   or with the green **Code → Download ZIP** button on GitHub, then unzip it and open a terminal in that folder.

2. **Build** the app:
   ```sh
   ./build.sh
   ```
   This compiles `PriceCheck.swift` into `PoE2MacPriceCheck.app` in the same folder and signs it locally. Because you build it yourself, macOS won't show the "unidentified developer" warning.

3. **Keep the app where it is.** `PoE2MacPriceCheck.app` runs `price.py` from the folder it sits in, so don't move it to `/Applications` on its own. If you want it elsewhere, move the whole folder.

## Run

```sh
open PoE2MacPriceCheck.app
```

or double-click it in Finder, or find "PoE2MacPriceCheck" with Spotlight (⌘ Space).

There's no Dock icon. A **$ icon appears in the menu bar** (top right, next to the battery and clock). Then, in game:

1. Hover an item.
2. Press **Ctrl+C**.
3. The price window appears next to the cursor within a second or two. Click it to close it, or it closes by itself after 20 seconds.

The window stays on top of the game in full screen and is kept inside the screen when the item is near an edge.

### Menu bar

| Menu item | What it does |
|---|---|
| Pause / Resume | While paused, copying items does nothing and the icon becomes ⏸. Useful when you only want to copy text. |
| Open at login | Starts the app automatically when you log in to macOS. |
| Language | Automatic (your Mac's language, English if it isn't one of the above) or any of the listed languages. Saved for next time. |
| Quit, ⌘Q | Closes the app and removes the icon. |

Item names, mods and currency names stay in English, because that's how the game and the trade site give them.

### Command line

The price check itself is a plain Python script, so you can use it without the app:

```sh
python3 price.py                # reads the item from the clipboard
pbpaste | python3 price.py -    # reads the item from stdin
python3 price.py --json         # prints JSON instead of text (this is what the app reads)
```

## How it works

```
 Ctrl+C in game ──► clipboard ──► PoE2MacPriceCheck.app ──► price.py ──► pathofexile.com trade API
                                  (watches clipboard)     (parse, search, fetch)
                                         ▲                      │
                                         └──── JSON result ◄────┘
```

1. **The app watches the clipboard.** macOS has no "clipboard changed" event, so the app checks the clipboard's change counter every 0.3 s (a cheap call). When new text starts with `Item Class:`, it's a PoE2 item.
   It does not press the copy keys itself: the game ignores synthetic key presses, so you press Ctrl+C.
2. **`price.py` parses the item:** rarity, name, base type and mods. It understands both the normal copy and the advanced copy (with tier ranges like `46(36-52)` and section headers like `{ Fractured Prefix … }`).
3. **It matches each mod to a trade stat id**, by turning the mod text into a template (`+51 to Accuracy Rating` → `# to accuracy rating`) and looking it up in the trade site's stat list.
4. **It searches the trade API** for online listings, sorted by price, fetches the 10 cheapest and takes the median.
5. **The app draws the result**, with currency icons from the trade site.

### How the search works

The in-game search asks for items with exactly your values, so for a rare with 6 mods it usually finds nothing. This tool:

- searches each mod from **90% of your item's value** (`RELAX = 0.9` in `price.py`), so close rolls count;
- ignores **rune** mods, because socketed runes come out of the item;
- searches **uniques by name**;
- if no listing has *all* the mods, runs **one wider search** that only needs half of them, and says so in the window ("items with 4 of 7 mods").

It makes at most **2 searches and 1 fetch per item**, to stay within the trade API's rate limits.

### Rate limits

The trade API limits searches per IP address. Observed in December 2026:

| Limit | Penalty if exceeded |
|---|---|
| 5 searches per 10 s | 60 s |
| 15 searches per 60 s | 300 s |
| 30 searches per 300 s | 1800 s |

If you hit one, the window tells you how many seconds to wait. Checking more than ~7 items per minute will get you there. These limits are set by Grinding Gear Games, not by this tool.

## Working on the code

### Files

| File | What it is |
|---|---|
| `price.py` | Parsing, trade search and JSON output. Python 3 standard library only. |
| `PriceCheck.swift` | The menu bar app: clipboard watching, the window, the menu and all translations. AppKit, one file. |
| `build.sh` | Compiles the app and writes its `Info.plist`. |
| `test_price.py` | Unit tests for parsing and query building (no network). |
| `.cache/` | Created on first run: trade data (`stats.json`, `items.json`, `static.json`), currency icons and `app.log`. Not in git. |

### Tests

```sh
python3 -m unittest test_price
```

The tests cover parsing a rare, the advanced copy format, magic item names, uniques and the relaxed/count queries. They don't call the API.

On GitHub, every pull request runs these tests and builds the app on a Mac (`.github/workflows/test.yml`). `main` only changes through pull requests, and only when that check passes.

### Change and rebuild

- **Changed `price.py`?** Nothing to rebuild. The app runs the script fresh on every item.
- **Changed `PriceCheck.swift`?** Quit the app from the menu bar, then:
  ```sh
  ./build.sh && open PoE2MacPriceCheck.app
  ```

To try a change to the search without the game, copy an item's text from anywhere and run `python3 price.py`.

### Add or fix a language

All window and menu text is in the `strings` table at the top of `PriceCheck.swift`.

1. Copy the `"en"` block, change its code (for example `"ja"`) and translate the values. Keep `%ld` (a number) and `%@` (a text) in each string. If your language needs them in another order, number them: `%2$ld … %1$ld`.
2. Add the code and the language's own name to `languages` just above.
3. Rebuild. Any key you leave out falls back to English.

`price.py` reports errors as a key (`rate_limit`, `network`, `not_an_item`, `api_error`) plus an English message, and the app shows the translation for that key. Its command-line output is English only.

### Cache

`price.py` downloads the trade site's stat, item and currency lists once and keeps them in `.cache/` forever. **After a game patch adds new mods or bases, delete `.cache/`** (or just the `.json` files) so it downloads fresh ones.

### Debugging

- The app writes to `.cache/app.log` (start, each item copied, errors such as the login item failing).
- If the window shows an error instead of a price, that's the text `price.py` printed. Run `python3 price.py` in a terminal with the same item in the clipboard to see it.

### Known limits

- Mods worded as "reduced" that the trade site only lists as negative "increased" are not matched yet, so they're left out of the search.
- Prices in different currencies are not converted. The median uses the most common currency among the 10 cheapest listings.
- Listing prices are asking prices, not sale prices, and price fixers exist. Treat the result as a guide.

## Contributing

Issues and pull requests are welcome: new languages or better translations (the non-English ones were machine-assisted, so native speakers are very welcome to fix them), better mod matching, currency conversion, anything that makes it more useful. Please run the tests before sending a change.

## Disclaimer

This is a fan-made tool, not affiliated with or endorsed by Grinding Gear Games. It only reads your clipboard and calls the public trade API, the same one the trade website uses. It does not read game memory, inject anything into the game or automate input.

## License

[MIT](LICENSE). You can use, copy, change, share and sell it, as long as the license notice stays with the code.
