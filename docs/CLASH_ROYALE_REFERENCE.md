# Clash Royale mechanics reference for CROWNFALL

> Research notes, not a specification to copy blindly. This document records publicly documented mechanics that can inform CROWNFALL's own implementation. Gameplay values must be rechecked before each balance pass because Clash Royale changes over time.

**Last checked:** 2026-12-22 (expanded with December 2026 official card-system documentation)  
**Scope:** Standard 1v1 battle rules and general troop/card combat concepts. Event modes may use different rules.

## 1. Verified standard match rules

| Mechanic | Reference behavior | Evidence / confidence | CROWNFALL status |
|---|---|---|---|
| Main battle duration | 3 minutes | Supercell's current Elixir help page describes minutes 1–3 of battle. The historical 2019 rules update states the full match became 5 minutes. | Implemented: 3-minute regulation. |
| Overtime | Up to 2 additional minutes | Supercell's current Elixir page documents overtime minutes 4 and 5; 2019 update explicitly says overtime lasts 2 minutes. | Implemented: 2-minute overtime. |
| Elixir generation, minute 1 | x1 | Official Supercell support | Implemented: 2.8 seconds per elixir at x1; x2 and x3 scale by the multiplier. |
| Elixir generation, minute 2 | x1 | Official Supercell support | Implemented: 2.8 seconds per elixir at x1. |
| Elixir generation, minute 3 | x2 | Official Supercell support | Implemented: double elixir starts at the beginning of minute 3. |
| Elixir generation, overtime minute 1 | x2 | Official Supercell support | Implemented: double elixir for the first overtime minute. |
| Elixir generation, overtime minute 2 | x3 | Official Supercell support | Implemented: triple elixir in the final overtime minute. |
| Overtime resolution | First Crown Tower destroyed during overtime wins; if time expires, the side with the lowest single Tower HP loses. | Supercell 2019 tiebreaker rules and current battle structure | Implemented: sudden-death tower win and lowest absolute tower HP check. |
| Card cycle | After playing a card, play four other cards before it returns to the hand. | Supercell 1v1 help page | Planned; verify implementation when deck/hand work resumes. |

Sources:
- [Supercell Support (Russian): Elixir rules](https://support.clashroyale.com/hc/ru/articles/49484936933403-%D0%AD%D0%BB%D0%B8%D0%BA%D1%81%D0%B8%D1%80)
- [Supercell Support: 1v1 Battle and card cycle](https://support.clashroyale.com/hc/en-us/articles/49484904683803-1v1-Battle)
- [Supercell, November 2019 update: five-minute battles and two-minute overtime](https://supercell.com/en/games/clashroyale/blog/release-notes/november-update/)
- [Supercell, September 2018 update: tower-HP tiebreaker](https://supercell.com/en/games/clashroyale/blog/release-notes/the-party-button-update-2/)

## 2. Combat parameters to collect per unit

Do not treat a card's displayed damage and attack interval as the complete combat model. For each troop/building, collect:

- Elixir cost and card type.
- Hitpoints (HP).
- Damage per hit and damage per second (DPS), where applicable.
- Hit time / attack interval.
- First-hit or attack-load behavior.
- Melee or ranged attack range.
- Movement speed and movement type.
- Valid target classes: ground, air, buildings, or combinations.
- Target preference / target-selection rules.
- Splash radius, projectile speed, and projectile behavior, if applicable.
- Spawn count, spawn delay, and deployment time.
- Special effects: stun, slow, knockback, shield, healing, death damage, etc.
- Level and balance-update date for every numeric value.

### Important terminology

- **Hit time** is the time interval between attacks. Some in-game labels call this “Hit Speed” even though the displayed unit is seconds.
- **First hit / load time** can make the first attack happen sooner or later than a simple full attack interval would suggest. Troops can build up part of an attack while moving.
- **DPS** is useful for comparison, but it does not replace per-hit damage, attack timing, target rules, or animation/projectile timing.

Reference:
- [RoyaleAPI: Hit Speed vs Hit Time](https://help.royaleapi.com/en/faq_hit_speed.html)
- [RoyaleAPI: Hit Time, Load Time and First Hit](https://royaleapi.com/blog/secret-stats?lang=en)

## 3. Card data sources and limitations

- [RoyaleAPI card database](https://royaleapi.com/cards) is useful for browsing card stats, balance context, and current meta.
- [RoyaleAPI public card metadata repository](https://github.com/RoyaleAPI/cr-api-data) provides structured card metadata such as card key, name, elixir cost, type, rarity, and arena.
- RoyaleAPI's public site is an analytics/reference source, not an official Supercell specification. Verify numeric combat values against current in-game information or a more recently extracted dataset before treating them as implementation truth.
- Do not scrape or bundle copyrighted game assets. CROWNFALL uses original names, models, textures, sounds, UI, and code.

## 4. Arena and placement research checklist

The following details still need reliable measurement or source-backed confirmation. Do not invent exact tile dimensions from screenshots.

- Arena playable width and length in tiles.
- River width and exact lane/bridge coordinates.
- Legal deployment area for ordinary troops.
- Special deployment exceptions for spells or cards with anywhere-placement behavior.
- Tower positions, attack ranges, target priorities, and activation conditions.
- Pathfinding around bridges and buildings.
- Whether units can change lanes and under what conditions.

For CROWNFALL, the intended placement behavior is:
- Preserve the player's selected lane / lateral coordinate.
- If the selected depth is on the opponent's side, clamp it to the nearest legal deployment position on the player's side.
- Keep the preview marker at the actual snapped deployment position.
- Special cards may later define their own placement rules.

## 5. Tower and match-resolution research checklist

Collect separately for Princess/Crown Towers and King Tower:

- HP by level.
- Damage per shot.
- Attack interval / hit time.
- Range and target classes.
- Activation rules for the King Tower.
- Projectile travel time and whether damage applies on impact.
- Tower-count and tie-breaker rules at the end of regulation and overtime.

Do not assume all towers share the same values or behavior.

## 6. Implementation guidance for CROWNFALL

1. Keep reference values in data resources / configuration, not scattered through gameplay code.
2. Separate reference values from CROWNFALL's chosen balance values.
3. Record source URL, date checked, level, and any assumptions beside each imported value.
4. Implement mechanics in small testable systems: elixir clock, card cycle, deployment validation, target selection, attack timing, projectile resolution, tower rules, match resolution.
5. Use original CROWNFALL assets and presentation. The reference is for learning and behavior, not copying protected art, audio, branding, or source code.
6. Treat official Supercell help pages as the strongest source for published rules; use RoyaleAPI and technical community research as secondary sources for detailed stats and engine behavior.

## 7. Known differences in the current CROWNFALL prototype

The prototype follows the documented standard match duration, elixir phase schedule, and overtime resolution:

- Regulation: 3 minutes.
- Overtime: up to 2 minutes.
- Elixir: x1 / x1 / x2 / x2 / x3 by minute.
- Prototype generation interval: 2.8 seconds at x1, scaled by the multiplier.
- Overtime: first Crown Tower destroyed wins; if no tower falls, the lowest single Tower HP determines the loser.

The Knight prototype uses scaled CROWNFALL balance values (160 HP / 24 damage), not the reference game's level-11 raw values. Its combat timing and target class follow the reference baseline: 3 elixir, ground targets, 1.2-second hit interval, 0.5-second first hit, and medium melee range.

## 8. Knight reference data

Current secondary reference data (CrownStats, checked 2026-12-22) lists the standard Knight as a 3-Elixir ground troop with 1,766 HP and 202 damage at level 11, a 1.2-second hit interval, 0.5-second first hit, medium movement speed, and medium melee range (about 1.2 tiles). These values can change with balance updates. CROWNFALL deliberately uses scaled prototype HP and damage while preserving the timing and target-class behavior. Source: [CrownStats Knight stats](https://crownstats.com/cards/knight).

## 9. Research log

| Date | Area | Result |
|---|---|---|
| 2026-12-22 | Elixir and match timing | Official support confirms x1, x1, x2 during regulation and x2, x3 during overtime. |
| 2026-12-22 | Card cycle | Supercell states that four other cards must be played before a used card cycles back. |
| 2026-12-22 | Attack timing terminology | RoyaleAPI distinguishes hit time from first-hit/load behavior. |
| 2026-12-22 | Knight reference data | Secondary current stats checked: 3 elixir, 1.2 s hit time, 0.5 s first hit, ground targets, medium movement, medium melee range. |


## 10. Current card-system structure (checked December 2026)

The current standard battle deck still contains **8 regular card slots**, with **4 cards in hand**. After a card is played, four other cards must be played before it returns. This is the core cycle rule, not an eight-card hand.

Modern Clash Royale also has three special deck slots:
- **Evolution Slot**: activates an unlocked Evolution for a card placed there.
- **Hero Slot**: activates a Hero or Champion form.
- **Wild Slot**: can activate an Evolution, Hero, or Champion form.
- Tower Troops are selected separately and do not consume one of the eight regular card slots.

Evolution cards require a card-specific number of cycles before the evolved form becomes available. Heroes have abilities that are activated during battle and cost Elixir. These are distinct mechanics and should not be approximated as ordinary troop cards.

Sources:
- [Supercell Support: Cards & Decks](https://support.clashroyale.com/hc/en-us/articles/49484924205595-Cards-Decks)
- [Supercell Support: Card Evolution](https://support.clashroyale.com/hc/en-us/articles/49484923993883-Card-Evolution)
- [Supercell Support: Heroes](https://support.clashroyale.com/hc/en-us/articles/49484957323163-Heroes)
- [Supercell Support: Tower Troops](https://support.supercell.com/clash-royale/en/articles/tower-troops-4.html)
- [Supercell: March 2026 deck-slot rework](https://supercell.com/en/games/clashroyale/blog/news/mid-march-update/)

## 11. CROWNFALL implementation scope

The first target is the **standard offline 1v1 battle**, not a recreation of Supercell's online service ecosystem. The battle foundation should cover:
- 8-card deck, 4-card hand, four-card cycle, Elixir costs and regeneration.
- Troop, spell, and building card behavior with card-specific deployment rules.
- Crown/King Tower combat, activation, damage, targeting, and match resolution.
- Tower Troop behavior as a separate tower configuration.
- Evolution and Hero/Champion slots as later battle extensions, with their own cycle/ability rules.
- AI that evaluates Elixir, lane pressure, threats, and available counters instead of spawning a unit on a fixed timer.
- Battle UI, placement preview, feedback, sound, and Android performance.

Collection progression, rewards, cosmetics, clans, seasons, matchmaking, and online PvP are separate product systems. They are not prerequisites for a reliable offline battle and should not be mixed into the battle simulation prematurely.

Implementation rule: keep CROWNFALL's names, art, models, sounds, and code original. Match documented gameplay behavior where it is clear; record uncertain or hidden values as CROWNFALL design decisions rather than pretending they are verified.
