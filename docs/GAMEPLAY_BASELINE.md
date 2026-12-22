# Gameplay baseline

## Match format

- 1v1 match on a portrait arena.
- Each side has one King Tower and two Crown Towers.
- Two bridges cross a central river.
- Destroying the enemy King Tower ends the match immediately.
- If regulation ends first, Crown Tower destructions determine the score.
- If Crown scores are tied, enter up to 2 minutes of overtime.
- At overtime expiry, compare Crown score, then the lowest remaining Crown Tower health ratio; exact tie is a draw.
- Current prototype uses 3 minutes of regulation and 2 minutes of overtime.

## Elixir

- Elixir cap: 10.
- Starting elixir: 5 (prototype setting; verify against the chosen reference ruleset before final balance).
- Both sides use the same regeneration interval in 1v1.
- Prototype base interval: 1 elixir per 1.8 seconds.
- Regulation: x1 for the first 2 minutes, x2 for the final minute.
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
- Tower projectiles currently home toward a living unit target.

## Modes

- Solo vs AI: intended to be fully playable without internet.
- Local versus: two devices on the same Wi-Fi network or one device hotspot, planned.
- Local co-op vs AI: planned as a separate ruleset after the 1v1 prototype.
- No online matchmaking or mandatory network dependency.

## Development rules

- Build and test one vertical slice at a time.
- Keep placeholder assets until core gameplay is stable.
- Keep gameplay data separate from UI as the project grows.
- CI success confirms import/export; it does not replace real-device gameplay testing.
