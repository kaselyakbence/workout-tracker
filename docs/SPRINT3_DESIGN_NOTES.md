# Sprint 3 design notes: where the app differs from the wireframes, and what was built without one

For the design agent, as input for the next round of wireframes. It lists what the built app does **visually and interactively** wherever that isn't exactly what `docs/wireframes/` draws: accepted differences, places where the wireframes and the spec disagree, states that no wireframe covers, and light mode. What the app does overall is in `SPRINT3_PRODUCT_SUMMARY.md`.

Screen numbers are those in `docs/wireframes/README.md`. Sizes are dp at 390 dp wide, read from the `.dc.html` markup. The full measurements are in `docs/fidelity/SPRINT3_REVIEW_1.md` and `SPRINT3_AUDIT.md`; each item's reasoning is in `DECISIONS.md`, section 5 (phases T0 to T9 and review 2).

## 1. Overall result

Every new and changed sprint 3 screen (1, 2, 3, 4, 6, 7, 10, 13, 26, 28, 29, 30, 34, 39 to 53) was compared element by element with its markup in dark mode, checked in light mode against the tokens, and checked at 360 and 412 dp, at 1.3× text and above a 3-button navigation bar. Everything matches except the items below. Text lines may differ by up to 0.4 dp each, because Flutter rounds each line to whole pixels.

## 2. Accepted differences (built differently from the drawing, on purpose)

If the wireframes should change to match the app, or the other way round, say so.

| Screen | Wireframe | App | Why |
|---|---|---|---|
| All dialogs (41, 43, 50, 51, Finish workout) | positioned as drawn on the canvas | **vertically centred** | Consistent with every dialog since sprint 1. |
| 7 Log: `kg \| lb` switch | each half 40 × 44 | 44 × 44; the lb pill sits exactly where drawn, kg 4 dp further left | 44 dp minimum touch target. |
| 30, 44 custom field chip pencil | 36 wide | 39 wide; pencil 1.5 dp further right | 44 dp target with the chip's padding. |
| 39 Statistics: the 0 label | "0" spread to the bottom of the chart area, level with the x labels | built as drawn | Open question Q26: the other labels sit above their lines, and the exercise graph puts labels on their lines. |
| 39 Statistics: range chips | four chips in one row | the row scrolls horizontally; "All time" is cut off at the edge at 390 dp | The drawn chips don't fit 390 dp. **Worth redesigning** (shorter labels such as "4 wk / 3 mo / 12 mo / All", or a segmented control). |
| 40 Streak banner, light mode | shadow 55 % black (dark artboard) | 18 % black in light | 55 % reads as a smear on a light background. Dark is as drawn. |
| 40 Streak banner: motion | not drawn | fades in and out over 200 ms | Not specified. |
| 49 Category filter sheet | fixed 612 high | as tall as its rows (scrolls when there are many) | The drawn height is a canvas frame with empty space. |
| 3, 49 filter pill | 150 wide in some artboards | natural width (138 for "Category: All") | The drawn width is a placeholder. |
| 29 Cardio Graph: chips | one row, clipped at the edge | wraps to a second row with many fields | Every field stays reachable. |
| 29 Cardio Graph: y axis | 15 to 35 | the exercise graph's rounded scale | The drawn values are placeholders. |
| 7, 29, light mode: changed-time dot | lime | `accentText` (`#4D6B00`) in light, lime in dark | Lime is about 1.2:1 on white. |
| 1 Home: routine line glyph | lime | same light-mode rule | As above. |

## 3. Wireframes and spec disagree (built as drawn; please resolve in the documents)

| Screen | Wireframe | Spec | Built |
|---|---|---|---|
| 30 Edit cardio activity | shows a locked **Type** row reading "Cardio" | CARDIO-1 calls the type internal; CARDIO-10 lists no Type row | The row is shown. Easy to remove. |
| 13 Settings | Categories row **between Import / Export and Hidden items** | "at the top of the DATA card" (CAT-5) | As drawn. |
| 4, 26 Rename mode | "None" stays plain; "+ New" is hidden | CAT-4: "None and + New dimmed or hidden" | As drawn (the narrower reading). |
| 4 New exercise | a **None** chip | sprint 1 decided "no None chip" | None chip, as drawn in sprint 3. |
| Chip heights (4, 26, 30, 47) | "+ New", the custom field chips, the Duration chip and "+ Custom field" are 46 high (link/div elements whose border adds to 44); preset chips are 44 (buttons) | not specified | Reproduced: **46 and 44 side by side**, centred on one line. Probably unintended in the markup; consider making all chips one height. |
| 43 Discard note | wraps to two lines at 390 dp | | As drawn. A shorter note would keep the button lower and steadier. |

## 4. Built without a wireframe

All built minimally, in the style of the neighbouring screens. These are the best candidates for new artboards. Copy is quoted exactly.

### 4.1 Statistics (39)

- **No data at all** (nothing ever finished): the empty-state layout of History (all) with a bar-chart glyph, "No statistics yet", "Finish an exercise and your totals, streak and trends will show up here." and the button "Log an exercise".
- **An empty window:** totals read 0, "No data" is centred over the empty chart grid, and "Nothing logged in this period." sits under a hairline in Most trained.
- **The earlier button at the start of history** is drawn disabled, and a right swipe does nothing.

### 4.2 Categories

- **No categories exist:** the filter pill still shows, and its sheet lists only "All exercises". The **Rename** button in New/Edit exercise is hidden.
- **Settings > Categories, empty:** the intro and "No categories yet. Create one when you add or edit an exercise."
- **Rename dialog usage line** (51) for 0 and 1: "No exercises use this category yet." / "1 exercise uses this category. It keeps it under the new name."
- **Errors:** duplicate and too-long names show inline under the Name field, as on Edit exercise.

### 4.3 Cardio

- **Edit session for a cardio session:** the layout of Edit session (25): the activity name, the date and time chips, a **Duration** field (hint "mm:ss, h:mm:ss or minutes") and one field per cardio field. A hidden field appears only if it holds a value. Save changes, and Delete session asks "This permanently removes {activity} from {date}. This can't be undone." Leaving with changes asks first.
- **Custom field sheet (44) for a hidden field:** "Hide field" reads **"Show field"**. "Hide field" only appears for a field that was already saved, not for a new one.
- **Edit cardio activity hint:** "Turning a field off hides it. Values you already saved are kept."
- **Saving fails** (for example two fields given the same name): "The fields could not be saved. Check their names and try again."; nothing about the fields is saved.
- **Unfinished cardio:**
  - Home banner: "Unfinished: Stairmaster · 25:00" over "expires in 2 days" (no set count);
  - Unfinished sheet: a section "UNFINISHED CARDIO", the title "Stairmaster · 25:00" and label/value rows for the values present;
  - discard dialog: "This deletes Stairmaster's unfinished session. This can't be undone."
- **Cardio on Home and History (all):** a card with label/value rows showing only the values present (the activity's own History tab also shows empty fields as "–").
- **Activity History, empty:** "Finished sessions for this activity will appear here, newest first." with "Log a session". **Graph, empty:** "Nothing logged in this date range. Finish this activity to see your progress here."
- **Hide activity dialog:** "It disappears from your cardio list and pickers. Its history stays in History, Calendar and Home. You can bring it back in Settings under Hidden items."
- **Hidden items:** cardio activities are listed with the exercises, alphabetically, with the meta "Cardio · last logged {date}". Empty: "No hidden exercises or cardio activities."
- **Routines:**
  - the picker shows "EXERCISES" and "CARDIO" group labels (only when both exist); choosing a category chip hides cardio;
  - run cards for cardio read "last 25:00", "In progress · 25:00", and the session's duration when done.
- **Log inputs:** an empty field shows a dimmed "–". "+" starts it at one step; "−" is disabled while it is empty.

### 4.4 Other

- **Import preview (24):** new rows "Cardio sessions" and "Routine completions", shown only when the file has any.
- **Calendar day card, routine finished after midnight:** "No workouts" with the routine line above it (Q25).
- **Swipe feedback:** main pages and tabs slide as pages; week, month and Statistics windows change in place with no slide or edge indicator. A swipe needs 56 dp of travel or a quick fling; an edge swipe starts within 24 dp of the left edge.

## 5. Light mode

No light wireframes exist; light was judged against `DESIGN_TOKENS.md`. The rule that came out of it (D26): **lime (`accent`) is only for fills, with dark text on them.** Anything accent-coloured that sits on a light background as a line, mark or text uses the darker `accentText` (`#4D6B00`). In dark mode the two are the same lime, so the dark wireframes are unaffected.

In sprint 3 this rule applies to:

- the selected category and field chips;
- the custom field chip and the dashed Rename-mode chips with their pencils;
- the "Finish exercise" outline button;
- the picker and filter-sheet radios;
- focused text fields and the date picker's "today" ring;
- the changed-time dot and the routine line glyph;
- the Most trained bars and the chart dots.

**Suggestion:** a light artboard for at least Home, the Log screen, the cardio Log and Statistics, so light mode has a visual reference rather than only tokens.

## 6. Interaction details a wireframe can't show

These behaviours affect how screens feel; any redesign should keep them or change them deliberately.

- **Date and time dialog (41):**
  - "Reset to now" appears only when the time was changed;
  - future dates and times can't be picked;
  - for an unfinished exercise resumed later, Reset goes back to when its first set was added (Q22).
- **`kg | lb` switch:** tapping the unit already in use does nothing, so an exercise that follows Settings keeps following it. A number being typed converts too.
- **Category filter:** resets to All every time Exercises is opened from the menu. It is kept when coming back from an exercise.
- **Finish workout dialog** when nothing was done: "Finish, keep routine as it was" is the only button.
- **Discard workout to Finish workout:** the bottom button changes by itself as soon as a set is added or a cardio duration is entered.
- **Cardio Duration:** typing accepts `25:00`, `1:05:00` or `25` (minutes), up to 24 hours. The display switches to `H:MM:SS` from one hour.
- **Streak banner:** the 5 seconds start when Home shows it, so leaving Home early doesn't show it again later.

## 7. Wording to check

- Settings > Distance and speed has the hint **"Used by cardio exercises."**; everywhere else the term is **cardio activity**.
- The cardio Log's main button reads **"Finish exercise"** (as drawn), while the rest of the cardio copy says "session". Consider "Finish session" for cardio.
- A routine run whose routine was deleted meanwhile is titled **"Workout"** (Q24).

## 8. Suggested next wireframe round (suggestions, not decisions)

1. Statistics range chips that fit 390 dp, and a decision on the "0" label (Q26).
2. Add the main states from section 4 as artboards: the cardio Edit session, the Statistics empty states, the Unfinished sheet and Home cards for cardio, and Settings > Categories empty.
3. Settle the conflicts in section 3 (the Type row, the Categories row position, one chip height).
4. Light-mode artboards (section 5).
5. If Q23 is accepted: a "Discard changes?" dialog for Edit exercise, Edit routine, Edit weight entry and Edit cardio activity. It can reuse Edit session's dialog ("Discard changes?", Keep editing / Discard).
6. If backup safety is planned for sprint 4: a "last backup" line or a reminder, probably in Settings > Import / Export and on Home.
