# expcheat — RoWorld edition

Cheat script for **RoWorld** (Roblox, place `137151641329864`, formerly RoFront).

RoWorld is a real-time territory-conquest map game: left click expands / attacks, the HUD
sells buildings (City, Factory, Port, Defense Post, Silo, SAM, Warship). So this script is not
an aimbot — it automates the clicking and the HUD, widens the camera, and adds server tools.

**File to run:** `roworld.lua` (paste this one)
`expcheat.lua` is the older generic version (aimbot / fly / noclip) — not needed for RoWorld.

---

## What it does

| Tab | Features |
|---|---|
| **Build** | Auto build loop: presses the game's own build button, then clicks your build point. Choose city / factory / port / defense / silo / sam / warship. "Build one now" single shot. Reads the price off the button and only buys when your gold covers it (toggleable). |
| **Clicker** | Auto clicker 1–40 CPS with jitter, cursor mode or locked build point. Faster expansion and attack waves than tapping. |
| **Camera** | Max zoom-out slider (up to 10 000, plus "Apply max zoom"), FOV, free camera (WASD pan), fullbright + fog removed. |
| **Server** | Anti-kick (keeps you in the server while idle), hop to the emptiest server, rejoin, copy JobId. |
| **Money** | Scans the client for gold values, then adds / multiplies / overrides them, with a lock and an original-value restore. |
| **HUD** | Lists every game button it detects, each is clickable, plus copy/print for debugging. |

## Hotkeys

- `RightShift` — show / hide the menu
- `F2` — set the build point under your cursor (needed for auto build)
- `F` — toggle the clicker
- `End` — unload everything

## How to run

1. Join a RoWorld server. **Solo mode (Relaxed / Standard / Brutal) is the easiest place to test** —
   no humans reacting while you learn the buttons.
2. Get an executor: Wave (Windows) or Delta (Android / iOS) are the strongest right now,
   Solara is free but weak. Attach it to Roblox.
3. Open `roworld.lua`, copy **all** of it, paste into the executor's editor, press Execute.
4. Press `RightShift` for the menu.

If you host the file somewhere raw (GitHub / pastebin), you can instead run:

```lua
loadstring(game:HttpGet("https://your-host/roworld.lua"))()
```

## Using auto build properly

1. Own some land and have gold.
2. Hover a tile **you own** and press `F2` (build point).
3. Build tab → timer 3 s → pick `city` → enable auto build.
4. Leave it running; check the HUD tab if nothing gets placed.

Build costs scale, so `defense` (cheap border post) early and `city` (troop cap) once income allows —
use the `HUD` tab to confirm the button text the game actually uses.

## Money: how honest it is

RoWorld keeps gold on the server, so nothing can *legitimately* create gold. What this tab edits is the
client copy of any gold value it finds:

- **Solo mode** — the simulation runs on your client, so new values are usually accepted and you can buy
  with them. This is the same trick the public "solo infinite gold" scripts use.
- **Public PvP** — within a moment the HUD usually snaps back to the server figure. The buys you made in
  that window mostly still register, so lock + spam-buy is the practical play.
- Solid income (factories, cities) is the honest path anyway: use (factories, cities) is the honest path anyway, use **auto build** with `factory`
  in your core — it is the income loop that does not depend on any exploit.

How to test it: Money tab → Scan gold values → set 1,000,000 → try to place a building. If the number
holds, you are in a state where gold editing sticks.

## Live gold overlay

The script finds the game's own gold label in memory-discovered UI (`PlayerGui`, label named `Gold`) and shows
your balance in a small box top-left, with the builder's last decision under it (`built city` / `skip: needs 125000 gold`).
Gold is read-only that way: it is the game's real number, not a guess. The Money tab is still the place to *write* values.

## Known limits

- Build buttons are found by matching keywords (`city`, `factory`, `port`, `defense`, …). If the game
  renames a button, it will not be found — open the **HUD** tab and tell me the exact text.
- Auto build clicks a fixed point, so it stops working if the map under that point is no longer yours
  (fog / enemy colour). Set a new point.
- Free camera can fight the game's own camera on some maps; turn it off if the view jitters.
- Nothing here bypasses anti-cheat checks — it is all client input, like a macro.

## Files

```
roworld.lua   the script (run this)
expcheat.lua  generic aimbot/movement version
```
