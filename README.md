<p align="center"><img src="brand/brewnear-app-icon.png" width="96" alt="BrewNear app icon"></p>

# BrewNear

**Coffee with the people next door.** A professional social app for people who work in nearby office towers. Build a profile around your designation, see who is around you and how far away, ask them for a coffee instead of sending a friend request, and chat once they accept.

## Open the app

`index.html` is the final app (Sky glass design). It is a single self-contained HTML file: open it in any browser, no build step or server needed. Best viewed at phone width or with browser device mode.

To host it, turn on GitHub Pages for this repository (Settings → Pages → deploy from `main`, root).

## What's in this repo

| Path | What |
|---|---|
| `index.html` | Final BrewNear app, Sky glass design, with real profile photos embedded |
| `photos/` | Source profile photos used in the app (`p0.jpg` …), user-provided |
| `brand/` | Logo mark, wordmark and app icon, SVG and PNG, light and dark versions |
| `prototypes/` | 5 clickable prototype directions (14 screens each); `prototypes/index.html` shows them together |
| `mockups/` | 6 static mockup options (3 screens each); `mockups/index.html` shows them together |
| `early-prototype/` | First working prototype (feed, communities, profiles) |

## Design directions

| # | Design | Feel |
|---|---|---|
| 1 | Espresso sunset | Orange and espresso, big "Open for coffee" cards |
| 2 | **Sky glass** (chosen) | Light blue, category icons, glossy + button |
| 3 | Navy and orange | Navy header band, corporate |
| 4 | Midnight swipe | Dark mode, swipe cards on home |
| 5 | Clean professional | White and blue, list style |

## Notes

- People, companies and posts are sample data. Replies are simulated and no real location is used.
- Photos are set in the `PHOTO` map inside `index.html` (person id → image URL or data URI). Swap an entry to change a face; people without a photo get a drawn avatar.
