# PhysiqueOS brand

From the brand identity board (v1.0). Seam B4 applies it to Android.

## Symbol

The "P" mark: a chamfered bowl and a slanted stem, drawn on 45° angles.

- Master: `assets/physiqueos/brand/physiqueos_symbol.svg` (500 × 650 units).
- Android: `android/app/src/main/res/drawable/ic_physiqueos_symbol.xml`, the
  same paths on the 108dp adaptive-icon canvas (scale 0.076, centred, inside
  the 66dp safe zone). If the master changes, update both; a test compares them.

## Colours

| Token | Hex | Role |
|---|---|---|
| Ink | `#0E1012` | primary dark; icon background (`@color/physiqueos_ink`) |
| Slate | `#1B1F23` | secondary dark |
| Off-white | `#F5F6F4` | light neutral |
| Lime | `#C6FF00` | brand accent; the symbol (`@color/physiqueos_lime`) |
| Cool slate | `#6E7781` | muted neutral |

## Typography (recommended)

- Space Grotesk: display and headings.
- Inter: interface and body.
- JetBrains Mono: data and metrics.

## Where it is applied

| Surface | Status |
|---|---|
| Android launcher icon (adaptive, themed) | done (M1, B4) |
| Android 12+ splash icon | done (M1, B4): the lime "P" on an ink circle; the window keeps upstream's canvas colour so it blends into the Flutter splash |
| Flutter splash, home app-bar logo, About dialog icon | still upstream's ONT artwork; not yet decided |
| App palette and fonts | the theme work (S9, M2) |
| iOS | not in scope (plan D4) |
