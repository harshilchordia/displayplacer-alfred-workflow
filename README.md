# Displayplacer Toggle

Toggles between saved display layouts using `displayplacer`.

## Usage

| Alfred | Action |
|--------|--------|
| `display` | Toggle active profile |
| `displays` | Open profile manager |
| `displays mirror` | Filter/select mirror profile |
| `displays newname` | Save current layout as new profile |
| `⌘ + Enter` on a profile | Reset and re-learn that profile |

## Profiles

Each profile stores two display layouts (A and B) and toggles between them.
Configs are saved in `~/.config/displayplacer/`.

## Setup

To teach a new profile:
1. Arrange displays in layout A
2. Select "Save as 'profilename'" in Alfred
3. Arrange displays in layout B
4. Select the profile again to save Config B

## Dependencies

- [`displayplacer`](https://github.com/jakehilborn/displayplacer) — install via `brew install displayplacer`
