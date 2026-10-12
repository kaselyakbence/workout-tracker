# Prompts for the implementing agent

Copy the prompt in section 1 into the new session (opened in the project repo, with `CLAUDE.md`, `docs/` and `docs/wireframes/` in place). Use section 2 to continue after each phase, section 3 for fidelity reviews.

The visual source of truth is **the wireframe set in `docs/wireframes/`** (28 phone-sized screens, 390 x 844). The goal is an MVP that looks like those wireframes, not something merely inspired by them.

## 1. Kickoff prompt

```
You are building "Workout Log" (working title), a local-first Android workout tracker in Flutter. The repository contains the full specification. Your job is to implement the MVP phase by phase so that it LOOKS like the approved wireframes and behaves exactly as documented.

THE WIREFRAMES ARE THE VISUAL SOURCE OF TRUTH
- Start with docs/wireframes/README.md. It maps every file to its screen. The wireframes are HTML files (docs/wireframes/*.dc.html) with inline styles: they will not render on their own, but you can read every exact value from them (hex colors, sizes, radii, padding, font sizes, copy text). Read the matching file for every screen you build and take numbers from it. If docs/wireframes/screenshots/ exists, look at those images too.
- The result must be recognizably the same design: near-black dark theme, same layout and proportions, same colors, same typography (Manrope for UI text, JetBrains Mono for numbers), same corner radii, same copy, same component shapes (lime accent fills, pill segmented tabs, pill chips, rounded cards, rounded-square FAB, left drawer with scrim, bottom sheets with a drag handle, numbered set rows, the "lollipop" chart with stems and dots). Do not redesign, "improve" or modernize anything. Do not let default Material 3 styling show through: default app bars, switches, drawer, dialogs, bottom sheets, snackbars, chips, text fields, date and time pickers must all be themed to match. If you think something in the design is wrong, say so in your report and keep the wireframe version until I decide.
- Only the dark theme was drawn. The light theme tokens in docs/DESIGN_TOKENS.md are partly derived. Build both token sets and verify every screen in both modes.

READ, IN THIS ORDER
1. docs/wireframes/README.md and docs/wireframes/*.dc.html (visual source of truth)
2. CLAUDE.md (rules, stack, architecture, conventions)
3. docs/PRODUCT_SPEC.md (behaviour rules with IDs)
4. docs/DATA_MODEL.md and docs/EXPORT_FORMAT.md (storage and backup format)
5. docs/SCREENS.md and docs/DESIGN_TOKENS.md (screen inventory, states, tokens, components)
6. docs/WIREFRAME_SAMPLE_DATA.md (the data the debug seeder must reproduce)
7. docs/MVP_PLAN.md (ordered build plan)
8. docs/DECISIONS.md (decisions, assumptions, gaps; you keep it updated)
docs/OLD_APP_MIGRATION.md is context only and is not part of the MVP.

Precedence when sources differ: wireframes for how it looks; PRODUCT_SPEC, DATA_MODEL and EXPORT_FORMAT for how it behaves; SCREENS and DESIGN_TOKENS fill gaps the wireframes do not cover (DECISIONS.md lists what is not wireframed). Never resolve a conflict silently.

HOW TO WORK
- Follow docs/MVP_PLAN.md strictly in order. This session: do Phase 0 and Phase 1 only, then stop and report.
- Phase 0 includes the theme tokens (dark and light), bundled fonts, AppScaffold and the styled left drawer. Verify the drawer against docs/wireframes/Drawer.dc.html (304 wide, scrim, highlighted active item, "Soon" tag on Routines) before moving on.
- Phase 1 (domain core and data layer) is pure Dart plus drift and must be fully unit-tested before any UI depends on it. Write the tests listed in MVP_PLAN.md Phase 1 alongside the code. After the repositories exist, build the debug-only seeder described in docs/WIREFRAME_SAMPLE_DATA.md (profile `base` first).
- Use design tokens from app/theme. Never hard-code colors, radii or text styles in feature code. Domain logic lives in domain/ and core/, never in widgets. All "now" values come from the injected Clock.
- Do not edit PRODUCT_SPEC.md, DATA_MODEL.md or EXPORT_FORMAT.md yourself. If you think they need to change, add a proposal to docs/DECISIONS.md (section 5) and ask me.
- If a document is ambiguous or silent, pick the smallest sensible option that is easy to change, add a dated line to docs/DECISIONS.md, and mention it in your report. If a decision would change documented behaviour, a spec rule or the look of a wireframe screen, stop and ask me.
- Check pub.dev for current package versions and APIs before using any package.
- Do not add anything out of scope (cloud sync, accounts, ads, billing, analytics, network calls, routines, cardio types, preset exercises). Put ideas in the parked list in docs/DECISIONS.md (section 6). Never commit *.bak files or any personal data.
- Run `dart format .`, `flutter analyze` and `flutter test` before finishing. All must be clean.
- Commit "phase N: <summary>" when the phase's acceptance criteria are met.
- If something is blocking before you can start, ask first; otherwise begin.

REPORT FORMAT
(1) What you built, (2) test results, (3) visual fidelity notes for anything UI-related (what you compared against which wireframe, remaining differences), (4) decisions and deviations, (5) open questions and what you need from me, (6) the next phase. Do not start the next phase until I say so.
```

## 2. Continue prompt (use for each following phase; replace N)

```
Continue with Phase N of docs/MVP_PLAN.md. Re-read CLAUDE.md, docs/DECISIONS.md (I may have answered open questions there or below) and the parts of docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md and docs/DESIGN_TOKENS.md that the phase references. First run `git status`, `dart format .`, `flutter analyze` and `flutter test` and confirm the repo is clean and green; if it is not, fix that first and tell me.

My answers and feedback since your last report: [answers, corrections, or "none"].

VISUAL FIDELITY PROTOCOL (mandatory for any phase that builds or changes UI)
1. Before coding, open the wireframe markup for each screen you will touch (the file-to-screen map is in docs/wireframes/README.md; look at docs/wireframes/screenshots/ too if it exists). Write a short list of the exact values you will use (colors, sizes, radii, spacing, font sizes, copy).
2. Build the screen from shared components and tokens. Match layout and proportions at 390 dp width, the wireframe width. The expected result is a pixel-faithful reproduction of the wireframe, within normal Flutter rendering differences.
3. Run the app on an Android emulator with a 390 x 844 dp window (for example a custom device of 1080 x 2340 px at about 443 dpi), with the fixed Clock (Mon 12 Oct 2026, 17:00), theme dark, unit lb. Load the debug seeder profile that docs/WIREFRAME_SAMPLE_DATA.md assigns to the screen (see its "Screen to profile map"), and take a screenshot of each screen state: default, empty variant, open drawer, sheets and dialogs, tab states.
4. Compare each screenshot with the wireframe, element by element: app bar, cards, spacing between elements, corner radii, colors, font family/weight/size, icon style, chips, buttons, drawer, sheets, dialogs, copy text. List every difference.
5. Fix every difference you can. Repeat 3 to 5 until a side-by-side comparison shows no visible difference. Only then call the screen done. Then run robustness checks, which are not fidelity targets: widths of 360 dp and 412 dp, font scale 1.3 (no clipping or overflow), and the same screen in light mode (judge legibility against docs/DESIGN_TOKENS.md, since no light wireframe exists).
6. In your report, include the per-screen comparison result and anything you could not match, with the reason.

Same rules as before: tokens only, domain logic only in domain/ and core/ with unit tests, all "now" through Clock, decisions logged in docs/DECISIONS.md, no scope creep, no default Material look leaking through. Finish with format, analyze, tests, a commit "phase N: <summary>", and the six-part report. Do not start the next phase until I say so.
```

## 3. Fidelity review prompt (after phases 3, 6 and 9)

```
Do a visual fidelity and behaviour review, no new features.
(1) For every implemented screen, compare the running app (dark and light) with its wireframe markup in docs/wireframes/ (and screenshots if present), using the seeder profiles from docs/WIREFRAME_SAMPLE_DATA.md. Check: layout and proportions, spacing, corner radii, colors, typography (family, weight, size), icons, chip and button styles, drawer, sheets, dialogs, copy text, empty states. Produce a table: screen, element, wireframe value, app value, status.
(2) Fix every difference that is a bug or a deviation. List any you intentionally kept and why.
(3) Re-check behaviour against docs/PRODUCT_SPEC.md for the areas implemented so far, especially: unit conversion and rounding, input parsing, workout grouping gaps (3h59, 4h00, 4h01), draft creation, persistence and expiry, hide vs delete rules, relative-time labels, time zone and offset handling. Add any missing tests.
(4) Look for logic inside widgets that belongs in domain/, hard-coded colors or sizes, default Material styling leaking through, DateTime.now() outside Clock, missing semantics labels on icon-only buttons, touch targets under 44 dp, and lists that are not lazy.
Report findings first, then fix, then re-run format, analyze and tests.
```

## 4. Tips for whoever runs the sessions

- Keep one phase per session, or two small phases at most. Phases 3, 4 and 8 are the riskiest (logging flow, graph, background timer); give them their own sessions.
- Make sure `docs/wireframes/` is committed in the repo so every session can read it. The `.dc.html` files are readable markup, but an agent cannot render them. For real visual comparison, open the wireframe canvas, screenshot each artboard and save the images as `docs/wireframes/screenshots/NN-title.png` (for example `01-home.png`, `07-log-sets.png`, with the numbers from `docs/wireframes/README.md`) and tell the agent to use them. If the wireframes change later, re-copy the files into the repo.
- After each UI phase, run the app yourself and flip between the emulator and the wireframe before saying "continue". Fidelity problems are much cheaper to fix at the end of each phase than at the end of the project.
- Phase 8 (background rest timer) needs a real device; emulators do not behave like phones with Doze and battery limits.
- Never commit the old app's `*.bak` file.

What to check by hand before approving a phase:

| Phase | Check by hand                                                                                                                             |
| ----- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| 0     | Drawer opens and closes, every item navigates, theme toggle flips dark and light                                                          |
| 1     | Test names cover the rules (conversion, grouping gaps, drafts, offsets); the seeder loads the `base` profile                              |
| 2     | Create, rename, hide and restore an exercise and a category; restart the app and confirm persistence; check duplicate-name errors         |
| 3     | Add sets, force-stop the app, reopen: sets still there. Finish is disabled with zero sets. Type `88.25` and `88,25`                       |
| 4     | Edit and delete a session; the graph updates; an empty range shows "No data"                                                              |
| 5     | Home totals match the sample (3 exercises, 15 sets, 140 reps, 9,304 lb); the draft banner shows; Save as finished keeps the original time |
| 6     | Calendar markers match History; switching week start reorders the grid; weight deltas have the right sign                                 |
| 7     | Export, wipe the app data, import: everything is back; importing the same file twice changes nothing                                      |
| 8     | Start the timer, lock the screen, wait: do you get the alert? Also with notifications denied                                              |
| 9     | Side by side with the wireframes in dark and light; large font size; TalkBack                                                             |

When the agent's report lists "decisions and deviations", read that part first. That is where spec drift starts.
