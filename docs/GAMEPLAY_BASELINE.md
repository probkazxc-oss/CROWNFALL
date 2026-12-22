# Gameplay baseline

## Match format

- 1v1 match on a portrait arena.
- Each side has one King Tower and two Crown Towers.
- Two bridges cross a central river.
- A match is won by destroying the enemy King Tower, or by having more Crown Towers standing when time expires.
- Initial target match length: 3 minutes, followed by 1 minute of overtime.

## Cards and elixir

- Deck size: 8 cards.
- 4 cards visible in the hand.
- Played cards cycle to the back of the deck.
- Elixir cap: 10.
- Elixir regenerates continuously; the exact rate will be tuned during playtesting.
- Initial prototype card: Knight, cost 3.

## Modes

- Solo vs AI: fully playable without internet.
- Local versus: two devices on the same Wi-Fi network or one device hotspot.
- Local co-op vs AI: planned as a separate ruleset after the 1v1 prototype.

## Development rules

- Build and test one vertical slice at a time.
- Keep placeholder assets until core gameplay is stable.
- Do not add online services or mandatory network dependencies.
- Keep gameplay data separate from UI as the project grows.
