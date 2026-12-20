# Catch a Star: Game Design (v1)

*Working title. Before publishing, check that no big game already uses the name.*

## One-line pitch
Stars fall from the night sky. **Catch them** before anyone else does, put them on your base, and they turn into **Starlings** that earn Stardust, even while you're offline. Other players can **steal** them from your base, so you have to defend them. Collect full **constellations** for permanent boosts.

## Why this concept
- It uses the proven loop from the research: **collect → earn while away → upgrade → steal or defend.**
- **The twist is catching instead of only stealing.**
  - Stars land at random spots, and a glowing ring shows where each one will hit **5 seconds early**.
  - The whole server races to grab them.
  - Meteor Showers cause wild rushes that make great clips for TikTok and YouTube Shorts.
- **Constellations** give players a long-term goal: a set to finish, which brings them back on days 8–28.
- The art is cheap: a dark sky, glowing stars, simple cute creatures. Low-poly works fine.

---

## Core loop (each session)
1. **Night falls** and stars start dropping, one every few seconds, anywhere on the map.
2. **Run to the landing ring** and touch the star to catch it.
3. **Carry it home.** While carrying, you're slower and you glow, so other players can tackle you to make you drop it.
4. **Put it on a pedestal** at your base. It hatches into a Starling that earns **Stardust every second**.
5. **Spend Stardust:**
   - more pedestals
   - faster run speed
   - a bigger catch radius
   - a stronger base shield
6. **Steal or defend.**
   - Sneak into another player's base and grab a Starling.
   - Defend your own base with the shield dome (60 seconds, then a cooldown) or by tagging thieves, which sends the Starling back.
7. **Fuse** 3 identical Starlings into one stronger one.

### Reasons to come back
| Timer | Hook |
|---|---|
| Every ~10 min | **Meteor Shower**: 30 seconds of fast star fall, with better odds of rare stars |
| Every 4 hours | **Wishing Star**: a guaranteed Rare-or-better star for everyone online |
| Offline | Starlings keep earning, capped at 8 hours. Players have to come back to collect |
| Daily | Login reward streak, days 1–7, with a free Epic star on day 7 |
| Weekly | A new constellation and a new limited Starling (the weekly update) |

---

## Starlings (rarity and earnings)
Every star rolls three things: a **rarity**, a **mutation** and a **size**.

| Rarity | Chance | Stardust/sec |
|---|---|---|
| Common | 60% | 1 |
| Uncommon | 25% | 4 |
| Rare | 10% | 15 |
| Epic | 4% | 60 |
| Legendary | 0.9% | 250 |
| Mythic | 0.1% | 1,200 |

| Mutation | Chance | Multiplier |
|---|---|---|
| None | 93.8% | ×1 |
| Golden | 5% | ×2 |
| Rainbow | 1% | ×5 |
| Void | 0.2% | ×10 |

| Size | Chance | Multiplier |
|---|---|---|
| Normal | ~94% | ×1 |
| Tiny | ~3% | ×0.5 (cute, collectible) |
| Big | ~2% | ×1.5 |
| Huge | ~1% | ×3 |

- **Fusing** 3 of the same Starling gives one at the next rarity tier, and it keeps the best mutation of the three.
- **Constellations:** collect specific Starlings (for example, all 5 "Ember" Starlings) to light up a constellation in your base's sky. Each finished constellation gives a **permanent** boost, like +10% Stardust or +5% luck.
- **Rare Starlings are on show** on your pedestals, with name tags in chat ("Alex caught a VOID HUGE Mythic!"). Showing off is the point.

---

## Stealing rules (fun, not griefing)
- **New-player protection:** a player's first **10 minutes** are steal-proof. This protects the early-quit number the algorithm cares about most.
- **You can only steal from players in your income tier or higher.** No bullying beginners.
- **Thieves are slow and glowing,** with a trail back to their base. The owner can tag them to send the Starling home.
- **Shield dome:** free to use, lasts 60 seconds, then a 90-second cooldown. Upgrades make it last longer.
- **Rank-based protection:** your best Starling can be locked against stealing at higher ranks.

---

## Monetization (v1 shop)
Odds for **every** random outcome are shown in the game. Luck boosts count as probability modifiers under Roblox rules, so they must show odds too. Regions where paid randomness is restricted get a fallback (see the research doc).

### Repeat purchases (developer products), the main earners
| Item | Price (Robux) |
|---|---|
| **Starter Pack** (first purchase only): 1 Epic star + 2× Stardust for 30 min | 49 |
| Personal Luck ×2, 15 min | 39 |
| **Server Luck ×2, 10 min** (everyone on the server benefits, and the buyer is announced as the hero) | 199 |
| Shield +5 min | 25 |
| Instant Fuse (skip the fuse timer) | 29 |
| Stardust packs (small / medium / big) | 49 / 199 / 799 |
| Summon a Meteor Shower now (server-wide, announced) | 349 |

### One-time passes (all with **free trials**)
| Pass | Price (Robux) |
|---|---|
| VIP: name tag, VIP area, +10% Stardust | 299 |
| 2× Stardust forever | 399 |
| Star Magnet: bigger catch radius | 249 |
| +3 Pedestals | 149 |
| Auto-Collect offline Stardust (no 8-hour cap) | 199 |

**Later (v2+):** season pass (free and premium tracks), private servers, a monthly subscription.

---

## First 3 minutes (most important part)
| Time | What happens |
|---|---|
| 0–10 sec | Spawn at your base at night. A star lands **right next to you** with a big arrow and the text "CATCH IT!" |
| 10–30 sec | Carry it to the glowing pedestal, it hatches, and Stardust starts ticking up |
| 30–60 sec | A big, flashing **"Buy +Speed"** button, so players get their first upgrade right away |
| 1–3 min | A tutorial **Meteor Shower** that guarantees one Rare. Fanfare, and the server sees "Alex caught a RARE!" |
| 3 min+ | Hint to fuse, and a hint to look at the Constellation board |

---

## Map (v1)
- One night-sky island with **8 player bases** around a central field where stars fall.
- A small **Observatory** in the middle with the shop, Constellation board and leaderboards.
- Server size: **8 players**, so stealing stays personal and the server stays lively.

---

## v1 build order (small steps; play-test after each)
1. **Falling stars and catching:** spawn stars, show landing rings, touch to pick up, carry, drop.
2. **Bases and pedestals:** claim a base, place Starlings, earn Stardust each second, show it in the UI.
3. **Rarity, mutations and sizes,** plus the odds UI.
4. **Saving** player data (Starlings, Stardust, upgrades) with DataStore, plus offline earnings.
5. **Upgrades shop** (Stardust): speed, catch radius, pedestals, shield.
6. **Stealing, shields** and the protection rules.
7. **Fusing and Constellations.**
8. **Meteor Showers, Wishing Star,** daily streak.
9. **Robux shop:** products and passes with free trials.
10. **Polish:** tutorial arrows, sounds, particles, announcements, then 2–3 thumbnails, an icon and a 15-second gameplay video.
11. **Soft launch.** Then a small ad test. Watch the early-quit rate, Day-1 return rate and playtime. Fix, repeat.

## Tech setup (tomorrow on your PC)
- **Roblox Studio** (free) is where the game runs and gets published.
- **Rojo** syncs code into Studio:
  - Claude writes the Luau scripts here in this repo.
  - The Rojo plugin in Studio pulls them in live.
  - Claude doesn't have to click around in Studio, which keeps usage low.
- You do the visual parts in Studio: placing the map, models and UI layout. Free assets come from the Creator Store or Kenney.
