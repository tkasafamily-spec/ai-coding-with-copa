# Catch a Star (Roblox)

- `RESEARCH.md`: what gets Roblox games played and earning money
- `GAME_DESIGN.md`: how the game works
- `src/`: all the game code (Luau)
- `CatchAStar.rbxlx`: a ready-to-open Roblox place built from `src/`

## Tomorrow: get it running (about 10 minutes)

### 1. Install Roblox Studio
Download it from https://create.roblox.com and log in.

### 2. Open the game
1. Download `CatchAStar.rbxlx` from this repo on GitHub (branch `claude/wonderful-archimedes-v7m75u`, folder `roblox-game`).
2. Double-click it, or use Studio > File > Open from File.
3. Press **Play**. The map builds itself: an island, 8 bases and a star field.

### 3. Turn on saving (optional for testing)
Saving needs the game published first: File > Publish to Roblox.

Then go to **Game Settings > Security > Enable Studio Access to API Services**.

Without this, the game still works but shows "not saving".

### 4. Test stealing with 2 players
Go to the **Test** tab, choose **Clients and Servers**, pick **2 players** and press **Start**.

### 5. (For coding together) Rojo live sync
Rojo lets Claude change the code here and have it appear in Studio instantly.
1. Install the **Rojo** plugin from the Creator Store, from inside Studio.
2. Install the Rojo program: https://rojo.space/docs/v7/getting-started/installation/
3. In this folder, run `rojo serve`.
4. In Studio, click Rojo > **Connect**.

## How to play
| Action | How |
|---|---|
| Catch a star | Run to the glowing ring and stand under the star when it lands |
| Bring it home | Walk into your base. It hatches onto a pedestal and earns Stardust every second |
| Steal | Hold **E** on someone else's Starling, then run home |
| Tackle | Press **F** next to someone carrying something: thieves drop the Starling, catchers drop the star |
| Shield | Press **Q**: 60 seconds of protection, then a cooldown |
| Shop / Starlings / Odds | Buttons on the left |
| Fuse | In the Starlings panel, 3 of the same Starling become 1 of the next rarity |

**Studio test mode:** while product and pass IDs in `Config.luau` are still `0`, buying anything in Studio is free, so you can test everything. In a live game, those items show "Coming soon!" until real IDs are added.

## What's built (v1)
- [x] Auto-built placeholder map (night island, 8 bases, observatory, star field)
- [x] Falling stars with 5-second landing rings, catching, carrying and slowdown
- [x] 6 rarities, 13 species, mutations (Golden, Rainbow, Void), sizes (Tiny, Big, Huge)
- [x] The best Starlings go on pedestals automatically and earn Stardust every second
- [x] Saving (DataStore), offline earnings (8h, or 24h with a pass), daily 7-day streak
- [x] Stardust upgrades: run speed, catch radius, pedestals, shield time
- [x] Stealing (hold E), tackling (F), shields (Q)
- [x] Protection for new players and for weaker bases
- [x] Fusing, plus 5 constellations with permanent bonuses
- [x] Meteor Shower every 10 min (luck x3), Wishing Stars every 4h (guaranteed Rare+), synced to real time
- [x] Tutorial: a star lands next to new players, then a guaranteed Rare after their first delivery
- [x] Robux shop: 8 products and 5 passes
  - Purchases are safe against double-granting
  - The server checks Roblox's paid-random-items policy
  - The Odds panel shows every chance
- [x] HUD with event timers, toasts, big banners, Rainbow color cycling, phone-friendly buttons

## Before publishing for real
1. **Make the products and passes:** Creator Hub > your game > Monetization.
   - Paste each ID into `src/shared/Config.luau` (`Config.Products` and `Config.Passes`).
   - Turn on **free trials** for passes in Creator Hub.
2. **Real Starling models:** put Models named after each species (e.g. `Lunabun`) in **ReplicatedStorage > StarlingModels**. They replace the glowing placeholder balls automatically. Each model needs a PrimaryPart.
3. **Sounds:** catch sound, rare fanfare, shower alarm (not added yet).
4. **Store page:** icon, 2–3 thumbnails (keep them all active for thumbnail personalization), and a 15-second gameplay video.
5. **Content questionnaire and maturity label** in Creator Hub.
6. **Soft launch** (see RESEARCH.md section 6), then a small ad test, then watch early-quit rate, Day-1 return rate and playtime.

## Tuning
Every number (odds, prices, timers, speeds) lives in `src/shared/Config.luau`.
