# Gameplay baseline

## Match format

- 1v1 match on a portrait arena.
- Each side has one King Tower and two Crown Towers.
- Two bridges cross a central river.
- Destroying the enemy King Tower ends the match immediately.
- If regulation ends first, Crown Tower destructions determine the score.
- If Crown scores are tied, enter up to 2 minutes of overtime.
- During overtime, the first Crown Tower destroyed wins immediately. If the full overtime expires without a tower falling, compare each side's lowest remaining single-tower HP (including the King Tower); lower HP loses, exact tie is a draw.
- Current prototype uses 3 minutes of regulation and 2 minutes of overtime.

## Elixir

- Elixir cap: 10.
- Starting elixir: 5.
- Both sides use the same regeneration interval in 1v1.
- Base interval: 1 elixir per 2.8 seconds in 1v1; x2 = 1.4 seconds, x3 ≈ 0.93 seconds.
- Regulation: x1 for the first 2 minutes, x2 for the final minute (starts with 60 seconds remaining).
- Overtime: x2 for the first minute, x3 for the final minute.
- Elixir accrual uses a carried timer remainder so phase changes do not discard accumulated time.

## Cards and elixir

- Target deck size: 8 cards.
- 4 cards visible in the hand.
- Played cards cycle to the back of the deck after the required intervening plays.
- Initial prototype card: Knight, cost 3.
- Full hand/deck UI and additional playable cards are intentionally deferred until core combat is stable.

## Towers

- Each side has one King Tower and two Crown Towers.
- King Tower starts inactive in the current prototype.
- Destroying either Crown Tower activates that side's King Tower.
- Towers reacquire targets continuously while valid enemies are in range.
- Tower projectiles home toward their unit target and resolve damage through one central damage handler.
- Inactive King Towers are excluded from troop target selection until activated.
- Side-tower destruction awards one crown and activates the King Tower.

## Modes

- Solo vs AI: intended to be fully playable without internet.
- Local versus: two devices on the same Wi-Fi network or one device hotspot, planned.
- Local co-op vs AI: planned as a separate ruleset after the 1v1 prototype.
- No online matchmaking or mandatory network dependency.

## Development rules

- Build and test one vertical slice at a time.
- Use lightweight procedural placeholder models while core gameplay is stabilized; keep draw calls and shadow cost low for Android.
- Keep gameplay data separate from UI as the project grows.
- Unit damage is centralized; dead units are marked once, their health bar is updated, and they are removed from targeting immediately.
- CI success confirms import/export; it does not replace real-device gameplay testing.
