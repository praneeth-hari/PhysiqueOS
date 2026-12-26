# PhysiqueOS brand

From the brand identity board (v1.0). Seam B4 applies it to Android.

## Symbol

The "P" mark: a chamfered bowl and a slanted stem, drawn on 45° angles.

- Master: `assets/physiqueos/brand/physiqueos_symbol.svg` (500 × 650 units).
- Android: `android/app/src/main/res/drawable/ic_physiqueos_symbol.xml`, the
  same paths on the 108dp adaptive-icon canvas (scale 0.076, centred, inside
  the 66dp safe zone).
- Flutter: `PhysiqueOSSymbolGeometry` in
  `lib/physiqueos/core/brand/physiqueos_logo.dart`.

If the master changes, update all three; tests compare them.

## Colours

| Token | Hex | Role |
|---|---|---|
| Training | `#FF7A21` | workouts |
| Food | `#B8F03A` | food; the app's accent and the Add button |
| Water | `#2F9BFF` | water |
| Walking | `#FFC81E` | steps |
| Music | `#9A6BFF` | music |
| Progress | `#FF4F6E` | trends and progress |
| Ink | `#0E1012` | the symbol's dark; icon background (`@color/physiqueos_ink`) |
| Slate | `#1B1F23` | dark of the board, not used by the app |
| Off-white | `#F5F6F4` | light neutral of the board, not used by the app |
| Lime | `#C6FF00` | the symbol (`@color/physiqueos_lime`) |
| Cool slate | `#6E7781` | muted neutral of the board, not used by the app |

The app is always dark (seam S9), on `#08090B`. Each part of the app has the one
colour above, so a card's colour says what it is about. Three things in
`lib/physiqueos/core/theme/physique_look.dart` make the look:

- `cardLight`: plain cards are a little lighter at the top, with a thin edge. A
  shadow cannot be seen on black.
- `glowCard`: a card in the colour of its part, lit from the top corner.
- `SectionTheme`: buttons, links and what is chosen take the colour of their
  part; the Gym tab and every page about workouts are orange. An accent the
  user picked in Settings stays everywhere.

Behind the title of each tab is a quiet light in the tab's colour
(`PhysiqueShell`). Text on all of these passes WCAG AA, which
`physique_theme_test.dart` checks.

The app follows the look of iPhones: a floating bar of glass, large titles,
iPhone switches, pages that slide in and give at their ends
(`physiqueThemeData`, `PhysiqueScrollBehavior`). Apple's own font may not be
used outside its systems.

## Photos

`assets/physiqueos/photos/` holds photos generated with Gemini by the project's
owner: a person on black with a warm light from the side.

## Typography

Inter for everything, no heavier than 500 (`physiqueTextTheme`, seam S9). The
bundled `Inter.ttf` draws every heavier weight as 500 (its `avar` table), so
upstream's bold text is calm as well.
Nunito draws the letters it has not, such as Cyrillic. The board recommended
Space Grotesk and JetBrains Mono as well; they are not used.

## Where it is applied

| Surface | Status |
|---|---|
| Android launcher icon (adaptive, themed) | done (M1, B4) |
| Android 12+ splash icon | done (M1, B4): the lime "P" on an ink circle; the window is black, like the Flutter splash after it |
| Flutter splash | done (M1, B4): the same lime "P", which gives way to six lights in the parts' colours that burst into the "P", then the greeting; on black |
| Version banner, About dialog icon | done (M1, B4): the "P" in lime (`PhysiqueOSLogo`) |
| App name in the app's text, every language | done (M1, B6): `tool/physiqueos/rebrand_arb.dart` |
| App palette | done (M2, S9): `AppPalette.dark` is ours (`lib/physiqueos/core/theme/physique_theme.dart`), and the app always uses it; text passes AA. Material You and a saved accent still override the accent |
| Fonts | done (S9): Inter, bundled for offline use, with Nunito as fallback |
| iOS | not in scope (plan D4) |
