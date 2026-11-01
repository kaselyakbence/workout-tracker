# Sprint 6 palettes

Authoritative colour values for the three themes in light and dark mode (six palettes). The same data is in `palettes.json`. Names are by mood and the same for everyone.

**Roles.** `bg` page background. `surface` cards, sheets, the menu. `border`, `border2`, `divider`: lines at three strengths. `track`: inactive tracks and badges (page bar, chart gridlines, set number discs). `text` and `muted`: body and secondary text. `tint`: the accent-tinted card behind hints. `primary`: fills, marks, lines. `onPrimary`: text and icons on a primary fill. `primaryText`: primary used as **small text or a link** on `bg` or `tint`; it equals `primary` when `primary` already has 4.5:1.

Use `primary` for fills and marks (3:1 is enough), `primaryText` for text (4.5:1), and never raw hex in feature code (THEME-3).

| Role | Cobalt light | Cobalt dark | Blush light | Blush dark | Forest light | Forest dark |
| --- | --- | --- | --- | --- | --- | --- |
| `text` | `#12161C` | `#E8EDF5` | `#2A2320` | `#F3EEEA` | `#141914` | `#E9EDE7` |
| `muted` | `#5C6676` | `#8F9BB0` | `#74695E` | `#AEA6A4` | `#5F6A5E` | `#98A397` |
| `bg` | `#E9EDF2` | `#0F1319` | `#F3EBDD` | `#201E1F` | `#E7EAE6` | `#121512` |
| `surface` | `#F7F9FB` | `#171C25` | `#FBF7EE` | `#2A2728` | `#F5F7F4` | `#1B1F1B` |
| `border` | `#CFD6DF` | `#263040` | `#DDCFB6` | `#403C3D` | `#CBD1C9` | `#2D342D` |
| `border2` | `#B9C2CE` | `#36435A` | `#CDBDA1` | `#514C4E` | `#B6BDB3` | `#3D463D` |
| `divider` | `#DAE0E8` | `#1D2530` | `#E6DAC5` | `#332F30` | `#D8DDD5` | `#222822` |
| `track` | `#D3DAE3` | `#222B38` | `#E4D7BF` | `#383435` | `#D1D7CE` | `#272E27` |
| `tint` | `#DCE6FA` | `#121D3A` | `#F9E2EA` | `#2E2127` | `#D8EBDF` | `#19261F` |
| `primary` | `#2457E6` | `#6C8CFF` | `#D6336C` | `#E87FA5` | `#1B6B47` | `#6CAC8C` |
| `onPrimary` | `#FFFFFF` | `#0F1319` | `#FFFFFF` | `#201E1F` | `#FFFFFF` | `#0F1511` |
| `primaryText` | `#2457E6` | `#6C8CFF` | `#C3275E` | `#E87FA5` | `#1B6B47` | `#6CAC8C` |

## Contrast check (computed)

WCAG ratios. Targets: text 4.5, marks and lines 3.0. Every pair passes.

| Pair | Target | Cobalt light | Cobalt dark | Blush light | Blush dark | Forest light | Forest dark |
| --- | --- | --- | --- | --- | --- | --- | --- |
| text on bg | 4.5 | 15.4 | 15.8 | 13.0 | 14.4 | 14.7 | 15.5 |
| text on surface | 4.5 | 17.2 | 14.5 | 14.4 | 12.8 | 16.5 | 14.1 |
| muted on bg | 4.5 | 4.9 | 6.6 | 4.5 | 6.9 | 4.7 | 7.0 |
| muted on surface | 4.5 | 5.5 | 6.1 | 5.0 | 6.2 | 5.3 | 6.4 |
| primary on bg (marks) | 3.0 | 5.0 | 6.1 | 3.9 | 6.3 | 5.3 | 6.9 |
| primary on surface (marks) | 3.0 | 5.6 | 5.6 | 4.3 | 5.6 | 6.0 | 6.3 |
| onPrimary on primary | 4.5 | 5.9 | 6.1 | 4.6 | 6.3 | 6.5 | 7.0 |
| primaryText on bg | 4.5 | 5.0 | 6.1 | 4.7 | 6.3 | 5.3 | 6.9 |
| primaryText on tint | 4.5 | 4.7 | 5.4 | 4.5 | 5.9 | 5.2 | 5.9 |

## Notes

- **Blush light:** `muted` is `#74695E` (not the first board value `#7B6F63`, which had only 4.1 to 1) and `primaryText` is `#C3275E`. Board 89 was updated to the corrected `muted`.
- **App icon:** one per theme, using each theme's **dark** `primary` with its dark `onPrimary` glyph: Cobalt `#6C8CFF`, Blush `#E87FA5`, Forest `#6CAC8C` (ICON-2).
- **Not themed:** the mock ad creative (a neutral placeholder) and its corner badge.
- **Mode System** picks Light or Dark from the phone. The default theme is Cobalt (THEME-1).
