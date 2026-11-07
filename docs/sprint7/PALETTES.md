# Sprint 7 palettes

The six palettes from sprint 6 plus **Neon**, the original lime look, as the fourth theme: eight palettes in all. The same data is in `palettes.json`. Names are by mood and the same for everyone. These values win over any board.

**Roles.** `bg` page background. `surface` cards, sheets, the menu. `border`, `border2`, `divider`: lines at three strengths. `track`: inactive tracks and badges. `text` and `muted`: body and secondary text. `tint`: the accent-tinted card behind hints. `primary`: fills. `onPrimary`: text and icons on a primary fill. `primaryText`: primary used as **small text, lines or marks**; it equals `primary` when `primary` already has the contrast.

**Rule (THEME-15).** Marks and lines use `primary` when it has 3:1 on the background, and `primaryText` otherwise. In practice only **Neon light** needs `primaryText` for marks: lime is only a fill there.

| Role | Cobalt light | Cobalt dark | Blush light | Blush dark | Forest light | Forest dark | Neon light | Neon dark |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `text` | `#12161C` | `#E8EDF5` | `#2A2320` | `#F3EEEA` | `#141914` | `#E9EDE7` | `#16181A` | `#ECEDEF` |
| `muted` | `#5C6676` | `#8F9BB0` | `#74695E` | `#AEA6A4` | `#5F6A5E` | `#98A397` | `#5C636B` | `#9BA1AA` |
| `bg` | `#E9EDF2` | `#0F1319` | `#F3EBDD` | `#201E1F` | `#E7EAE6` | `#121512` | `#F4F5F2` | `#0E0F11` |
| `surface` | `#F7F9FB` | `#171C25` | `#FBF7EE` | `#2A2728` | `#F5F7F4` | `#1B1F1B` | `#FFFFFF` | `#17191C` |
| `border` | `#CFD6DF` | `#263040` | `#DDCFB6` | `#403C3D` | `#CBD1C9` | `#2D342D` | `#D9DCD6` | `#2A2F36` |
| `border2` | `#B9C2CE` | `#36435A` | `#CDBDA1` | `#514C4E` | `#B6BDB3` | `#3D463D` | `#C3C8C0` | `#3A4048` |
| `divider` | `#DAE0E8` | `#1D2530` | `#E6DAC5` | `#332F30` | `#D8DDD5` | `#222822` | `#E5E8E2` | `#1F2328` |
| `track` | `#D3DAE3` | `#222B38` | `#E4D7BF` | `#383435` | `#D1D7CE` | `#272E27` | `#E3E6DF` | `#222629` |
| `tint` | `#DCE6FA` | `#121D3A` | `#F9E2EA` | `#2E2127` | `#D8EBDF` | `#19261F` | `#EEF7D2` | `#14180B` |
| `primary` | `#2457E6` | `#6C8CFF` | `#D6336C` | `#E87FA5` | `#1B6B47` | `#6CAC8C` | `#C8F25C` | `#C8F25C` |
| `onPrimary` | `#FFFFFF` | `#0F1319` | `#FFFFFF` | `#201E1F` | `#FFFFFF` | `#0F1511` | `#0E0F11` | `#0E0F11` |
| `primaryText` | `#2457E6` | `#6C8CFF` | `#C3275E` | `#E87FA5` | `#1B6B47` | `#6CAC8C` | `#59780A` | `#C8F25C` |

## Contrast check (computed)

WCAG ratios. Targets: text 4.5, marks 3.0. Every pair passes except the one marked, which is by design (Neon light uses `primaryText` for marks).

| Pair | Target | Cobalt light | Cobalt dark | Blush light | Blush dark | Forest light | Forest dark | Neon light | Neon dark |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| text on bg | 4.5 | 15.4 | 15.8 | 13.0 | 14.4 | 14.7 | 15.5 | 16.3 | 16.4 |
| text on surface | 4.5 | 17.2 | 14.5 | 14.4 | 12.8 | 16.5 | 14.1 | 17.8 | 15.0 |
| muted on bg | 4.5 | 4.9 | 6.6 | 4.5 | 6.9 | 4.7 | 7.0 | 5.6 | 7.4 |
| muted on surface | 4.5 | 5.5 | 6.1 | 5.0 | 6.2 | 5.3 | 6.4 | 6.1 | 6.8 |
| primary as mark on bg | 3.0 | 5.0 | 6.1 | 3.9 | 6.3 | 5.3 | 6.9 | 1.2 (by design) | 14.9 |
| onPrimary on primary | 4.5 | 5.9 | 6.1 | 4.6 | 6.3 | 6.5 | 7.0 | 14.9 | 14.9 |
| primaryText on bg | 4.5 | 5.0 | 6.1 | 4.7 | 6.3 | 5.3 | 6.9 | 4.7 | 14.9 |
| primaryText on surface | 4.5 | 5.6 | 5.6 | 5.2 | 5.6 | 6.0 | 6.3 | 5.1 | 13.7 |
| primaryText on tint | 4.5 | 4.7 | 5.4 | 4.5 | 5.9 | 5.2 | 5.9 | 4.6 | 14.0 |

## Notes

- **Neon dark** is the original palette, unchanged: lime `#C8F25C` on `#0E0F11`.
- **Neon light** is the old light palette with the same lime. Lime is `#C8F25C` as a fill with `#0E0F11` text on it (14.9 to 1). Marks, lines and small text use `#59780A` (4.7 to 1 on `bg`).
- **App icons:** Cobalt `#2457E6`, Blush `#D6336C` and Forest `#1B6B47` with a white glyph (the light-mode primaries), and Neon keeps the original lime tile with a dark glyph (ICON-9, ICON-10).
- **Not themed:** the mock ad creative and its badge.
- **Mode System** picks Light or Dark from the phone. The default theme is Cobalt.
