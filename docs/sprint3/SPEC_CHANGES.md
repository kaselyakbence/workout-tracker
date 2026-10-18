# Sprint 3 spec changes

This file is the **behaviour contract for sprint 3**. It revises rules in `PRODUCT_SPEC.md` (as merged after sprint 2) and adds new ones. Where it conflicts with `PRODUCT_SPEC.md`, this file wins. In phase T0 the agent merges it into `PRODUCT_SPEC.md`, after which this file stays as the change record.

`N#` refers to an item in `docs/TEST_NOTES.md` (items 14 to 24 are new, see `TEST_NOTES_ADDITIONS.md`). Wireframe numbers are those in `docs/wireframes/README.md` (new ones: 39 to 53). Items marked **[assumption]** are listed in `DECISIONS_SPRINT3.md`.

**Removed from the product:** the Categories page, its drawer item, its empty state and the Edit category sheet (section A10). **Cardio:** section B **replaces** the sprint 2 cardio draft (CARD-1 to CARD-15, marked "not current" in `PRODUCT_SPEC.md` section 18); delete that draft when merging.

---

## A. Changes from the owner's phone testing

### A1. No share button (N14)
- **HOME-5** (share summary) is **removed**: no share button, no share-text code. (`share_plus` stays for the export fallback.)

### A2. Date and time on the Log screen (N15)
- **LOG-1'** replaces the date and time chips of LOG-1. The Log screen has **no date or time chips**. "Add set" shares its row with a **date/time button** (54 x 54, calendar-clock icon) and is narrower accordingly (wireframe 7).
- **LOG-11** (new). The button opens a **modal** (wireframe 41): title "Date and time", note "When you did this session. It can't be in the future.", a **Date** field and a **Time** field (each opens the platform picker), **Reset to now** (shown only when changed), **Cancel**, **Done**. Future dates and times cannot be chosen (TIME-5).
- **LOG-12** (new). The default is `Clock.now` when the Log screen is first opened for a new session; it does not tick. When changed, the button shows an **accent dot** and the header reads `THIS SESSION · dd/MM HH:mm` (wireframe 42). A draft counts as changed when its `performedAt` differs from `createdAt` by at least a minute.
- Applies to strength, reps-only and cardio Log screens (cardio: the button sits in the bottom bar beside Finish exercise, wireframe 29). **Edit session keeps its chips** (wireframe 25).

### A3. Swipe convention (N16)
- **Hard right** = an edge swipe starting within about 24 dp of the left screen edge (opens the menu on main pages, existing). **Soft left/right** = a normal horizontal swipe anywhere in the content (existing: exercise tabs, NAV-1 to NAV-3).

- **NAV-10** Definitions as above.
- **NAV-11** **Main pages** (the drawer's order: **Home, Exercises, Cardio, Routines, Tools, Settings**): soft swipes move to the neighbouring page. No wrap-around. Hard right opens the menu. A stateful shell (for example `StatefulShellRoute` with a pager) is the expected implementation.
- **NAV-12** **Detail and sub pages** (anything with a back arrow or close X): hard right is **the same as the back arrow or X** (back to the screen the user came from: the Exercises or Cardio list, the run screen, Tools, ...). Edit screens with unsaved changes ask first, like Close. No menu on these pages.
- **NAV-13** **Pages with tabs** (an exercise page, a cardio activity page, **Tools > Weight**): soft swipes change the tab, exactly as NAV-1 to NAV-3 (Weight now keeps its tabs alive and preserves state like an exercise page).
- **NAV-14** **Pages with a period:**
  - **Tools > History:** soft right = **earlier week**, soft left = **later week**: both dates move by 7 days, the length is kept, the end date never goes past today.
  - **Tools > Calendar:** soft right = previous month, soft left = next month (within CAL-1). After a swipe the selected day is today (current month) or the 1st.
  - **Tools > Statistics:** soft right = earlier window, soft left = later window, moving by the window's own length (4 weeks, 13 weeks, 12 months); never past the current window; "All time" does nothing.
  - Direction everywhere: **right = earlier, left = later**.
- **NAV-15** **Scrollable areas win:** inside a horizontally scrollable widget (chart, month pills, range chips) the widget scrolls; a soft swipe elsewhere changes tab, page or period. Vertical scrolling is unaffected. While a drawer, dialog, modal or sheet is open there are no page swipes.
- **NAV-16** **System back gesture:** on phones with gesture navigation the system already treats the left-edge swipe as Back (the same result); the app must not trigger both (respect the system gesture insets). On phones with 3-button navigation the in-app edge swipe provides it.
- **NAV-17** **Future pages** declare their type (main, detail, tabbed, period) and follow the table; `CLAUDE.md` gets a copy of it.
- **NAV-18** Every swipe action has a **visible alternative** (back arrow, tabs, month pills, the Statistics earlier/later buttons, the History date fields).

| Page type | Hard right | Soft left / right |
|---|---|---|
| Main page | opens the menu | neighbouring main page (drawer order, no wrap) |
| Detail page | back (same as the back arrow or X) | nothing, unless tabbed or with a period |
| Tabbed (exercise, cardio activity, Weight) | back | previous / next tab |
| History (all) | back to Tools | earlier / later week |
| Calendar | back to Tools | previous / next month |
| Statistics | back to Tools | earlier / later window |

### A4. A finished routine is recorded and shown (N17)
- **ROUT-16** (new). **Finish workout** (any finish option) with **at least one exercise done** records a **routine completion**: routine id (if it still exists), the routine's **name as typed at that moment**, the run's start and the finish time. Discarding (ROUT-17) or finishing with nothing done records nothing.
- **HOME-2'** (extends HOME-2). When the latest workout belongs to a completion, Home shows a **text line** above the exercise cards: a small accent play glyph, "Routine" in muted text and the routine's name in bold (wireframe 1). It is **text, not a badge**. A workout belongs to a completion when its latest entry's `finishedAt` falls within the completion's window (run start to finish time); the most recent completion wins.
- **HOME-13** (new). The **"DETAILS" label** is shown **only when there is no routine line**: with a routine the routine line replaces it; with exercises but no routine, "DETAILS" appears on the left (wireframe 53).
- **CAL-4'** (extends CAL-4). The selected-day card shows the same text line (play glyph, "Routine", bold name) for **each completion whose finish date is that day** (wireframe 10). The grid keeps its dumbbell markers.
- The record keeps its name if the routine is later renamed or deleted. Completions are included in the backup.

### A5. Finish workout dialog emphasis (N18)
- **ROUT-9'** Buttons top to bottom: **"Finish, keep routine as it was"** (primary, filled), **"Finish and update routine"** (secondary, outlined), **"Keep training"** (text). Everything else in ROUT-9 unchanged (wireframe 34).

### A6. Unit switch on the weight input (N19)
- **UNIT-13** (new). The **Weight** stepper card on the Log screen has a small **`kg | lb`** switch in its header (it replaces the unit in the label; wireframe 7). Choosing a unit **sets that exercise's own weight unit** (UNIT-10) as if chosen in Edit exercise, and **converts the number shown** so the weight stays the same (88 lb becomes 39.92 kg, UNIT-4 rounding); a value being typed converts too. From then on every place in UNIT-11 uses that unit. The Settings unit and stored kg are never changed. Edit exercise's "Settings (...)" option sets it back to "follow Settings". Not shown for Reps-only exercises or cardio.

### A7. Streaks (N20)
- **STREAK-1** A **week** follows the "Week starts on" setting. A week **qualifies** when it has at least `MIN_WORKOUTS_PER_WEEK` workouts (**1**, one constant). A workout (HOME-1) belongs to the week of its **last entry's local date**. Cardio sessions count.
- **STREAK-2** **Current streak** = consecutive qualifying weeks ending with the current week if it qualifies, otherwise ending with the previous week (the current week cannot break a streak until it ends); 0 if the previous week does not qualify either.
- **STREAK-3** **Best streak** = the longest run of consecutive qualifying weeks ever.
- **STREAK-4** **Banner:** when finishing an exercise makes the current week qualify for the first time and the streak (including this week) is **at least 2**, Home shows **"{n}-week streak"** with "You've trained at least once a week for {n} weeks." as a **floating card at the bottom of the screen** (20 dp from the sides, 28 dp above the bottom edge, soft shadow; wireframe 40). It **disappears by itself after 5 seconds**; tapping it dismisses it earlier; there is no close button. It is shown **once per week** (remembered with the week's start date) and sits above the content, not inside the scrolling list.
- **STREAK-5** Statistics shows the current and best streak (STATS-2).

### A8. Statistics tool (N21)
- **STATS-1** **Tools** gains a fifth tile, **Statistics** ("Totals and trends"), after Weight (wireframe 6), opening a page with back arrow and title "Statistics" (wireframe 39).
- **STATS-2** Content: **range chips** (4 weeks, 3 months, 12 months, All time; default **3 months**), a period label with earlier/later buttons (the visible alternative to the swipes), the **streak card** (current, best, "at least 1 workout a week"; independent of the range), **totals** (workouts, sets, reps, lifted), a **workouts chart**, and **most trained**.
- **STATS-3** **Windows** are whole units ending with the current one: 4 weeks = current week plus 3 earlier; 3 months = current week plus 12 earlier (13 weeks); 12 months = current month plus 11 earlier; All time = the whole history. Swiping or the buttons move the window by its own length (NAV-14).
- **STATS-4** **Totals:** **workouts** (HOME-1 groups with entries in the window), **sets** and **reps** (strength and reps-only entries), **lifted** (sum of reps x weight, whole number, **Settings unit**). Cardio sessions add to workouts only.
- **STATS-5** **Chart:** workouts per bucket: weeks (4 weeks, 3 months), months (12 months), years (All time). Lollipop style, 5 y ticks from 0 to a rounded maximum, x labels thinned when crowded, scrolls horizontally if needed.
- **STATS-6** **Most trained:** a switch **Exercises | Categories**; top 5 by **number of finished sessions** in the window, ties by name, with a proportional bar and the count. The Exercises list includes **cardio activities by name**. Hidden exercises and categories still count. Entries without a category (including all cardio) are left out of the Categories ranking.
- **STATS-7** Empty window: totals 0, "No data" in the chart, "Nothing logged in this period." under Most trained; a history with no finished entries at all shows a plain empty state (not wireframed).

### A9. Discard a started routine (N22)
- **ROUT-17** (new). On the run screen the bottom button is **"Discard workout"** (danger outline, with the note "Nothing is done yet. Once you log an exercise, use Finish workout.") **while nothing in the run is done and no run exercise has a draft in progress** (wireframe 43); as soon as anything is done or in progress it becomes **Finish workout** automatically. Discard asks for confirmation ("Discard this workout? You haven't logged anything in it yet, so nothing is lost. The routine itself stays as it is."), deletes the run only, records no completion and returns to the Routines list.

### A10. Categories: no page, a filter instead (N23)
- **CAT-1** The **Categories page, its drawer item, its empty state and the Edit category sheet are removed** (EX-13 is removed). Main pages: Home, Exercises, Cardio, Routines, Tools, Settings.
- **CAT-2** **Filter on Exercises** (wireframes 3, 48, 49; replaces the chip row of EX-9): under the search field a single **pill** reads **"Category: All ▾"**; with a category chosen it is accent-filled and reads **"{name} ▾"**. It opens a **bottom sheet** (wireframe 49), title "Category": a radio list with **"All exercises ({n})"** first and each visible category **alphabetically** with its count of visible exercises. **Tapping a row applies it and closes the sheet.** One category at a time. A category with 0 exercises stays listed (count 0); hidden categories are not listed. The pill and the search field combine with AND. The choice is **not remembered**: it resets to All each time the screen is opened. **[assumption]**
- **CAT-3** **Creating** a category: the **"+ New"** chip in New exercise and Edit exercise opens a **New category dialog** (wireframe 50: Name, Cancel, Save; name rules EX-10). The new category is selected for the exercise being edited. **[assumption]**
- **CAT-4** **Renaming:** a **"Rename"** button beside the "Category (optional)" label in New exercise (wireframe 4) and Edit exercise (wireframe 26) switches the chips into rename mode (each category chip dashed with a pencil, "None" and "+ New" dimmed or hidden, the button reads "Done", hint "Tap a category to rename it."). Tapping a chip opens the **Rename category dialog** (wireframe 51: shows "{n} exercises use this category. They keep it under the new name."). The rename applies everywhere.
- **CAT-5** **Hide and show:** **Settings > Categories** (new row at the top of the DATA card; wireframe 52) lists every category with its exercise count and a **switch** (on = shown). A hidden category is removed from the filter sheet and the category chips; its exercises keep the link and their history (EX-11); turning the switch on restores it. **Hidden items** (wireframe 28) now lists **hidden exercises only**.
- **CAT-6** Still **no deletion** of categories (EX-7).

---

## B. Cardio, version 2: its own area

- **CARDIO-1** **Cardio is its own area of the app, not part of Exercises.** It has its own drawer item (between Exercises and Routines) and its own list of **cardio activities** (a treadmill, a stair machine, rowing...). Cardio activities **never appear in the Exercises list**, New exercise has **no cardio type**, and cardio activities **have no categories**. (Technically they remain exercise rows of type `cardio`; the type is internal.)
- **CARDIO-2** **Cardio list** (wireframe 45; empty state 46): header with menu button and "Cardio"; a card per activity with name, a meta line (relative time of the last session, "No sessions yet" if none; FMT-1) and, at the right, the **last session's duration** with the caption "last session"; a "+" button (28 dp above the safe area) opens the **New cardio activity** sheet (wireframe 47: Name, **Fields to log**, Cancel, Save). Tapping a card opens the cardio activity page (CARDIO-5).
- **CARDIO-3** **Fields.** Duration is always logged. In addition an activity has any number of **fields**, each a **preset** or a **custom field**:

  | Preset key | Label | Display unit | Stored as | Step |
  |---|---|---|---|---|
  | `distance` | Distance | km or mi | metres | 0.1 |
  | `speed` | Speed | km/h or mph | km/h | 0.5 |
  | `incline` | Incline | % | percent | 0.5 |
  | `level` | Level | none | number | 1 |
  | `heart` | Heart rate | bpm | integer | 1 |
  | `calories` | Calories | kcal | number | 10 |

  A **custom field** has a **name** (1 to 30 characters, unique within the activity, case-insensitive), an optional **unit** (up to 12 characters, free text) and a **step** (0.1, 1, 5 or 10). Values are numbers (up to 2 decimals), stored as typed; custom units are never converted.
- **CARDIO-4** Every field has a **position** (presets in catalog order, then custom fields in creation order) and a **hidden** flag. Hiding removes it from the Log screen and Graph chips but **keeps saved values**, which still show in History; it can be shown again.
- **CARDIO-5** **Cardio activity page** (wireframe 29): back arrow (to the Cardio list), name, pencil (Edit cardio activity); tabs **Log | History | Graph** (swipeable, NAV-13). **Log:** a compact **Duration** card (`MM:SS`, or `H:MM:SS` from one hour; minus/plus = one minute; typing accepts `mm:ss`, `h:mm:ss` or plain minutes), one **stepper card per visible field** in two columns (label with unit), a notes field, and a bottom bar with **Finish exercise** and the date/time button (LOG-11). No rest timer, no "Add" button, no set list.
- **CARDIO-6** **Session = one set of values:** a duration (at least 1 second) and one number per visible field; a value left empty is stored as nothing. **No intervals.** **Prefill** comes from the **most recent finished session** of that activity (duration and every visible field); otherwise duration `00:00` and empty fields (`–`). Input rules as UNIT-5.
- **CARDIO-7** **Draft:** the values are kept as a draft once the duration is at least 1 second (one draft per activity, updated on every change, expiry as DRAFT-4). **Finish exercise** is disabled while the duration is under 1 second. The Home banner and the Unfinished sheet show `{activity} · {duration}` and the values as label/value rows.
- **CARDIO-8** **History tab:** a card per session with date, time and the edit pencil, then **stacked rows** `Label  value` (Duration first, then fields in position order; hidden fields that have a value included). **Edit session** for a cardio entry reuses wireframe 25's structure (date/time chips, duration field, one field per cardio field, Save changes, Delete session with confirmation); not wireframed, build minimally.
- **CARDIO-9** **Graph tab:** metric chips **Duration** plus one per visible field; **one point per session** in the range, plotting that session's value (duration in minutes); tiles **Best** and **Sessions**; range, axis and empty-state rules as GRAPH-2 to GRAPH-7; custom fields show their unit.
- **CARDIO-10** **Edit cardio activity** (wireframe 30): name, a **Fields to log** group (Duration locked, the six presets as toggle chips, each custom field as a toggle chip with a pencil that opens the **Custom field sheet** (wireframe 44: Name, Unit, Step, Save, Cancel, Hide field), and a dashed **"+ Custom field"** chip), Save changes and **Hide activity**. No category, unit or rest-time rows. The same Fields to log group is in New cardio activity (wireframe 47).
- **CARDIO-11** **Everywhere else, cardio counts** (owner decision): a cardio session is one exercise in Home's "exercises" tile and adds nothing to sets, reps or lifted; its Home card shows label/value rows; it appears in the workout grouping, History (all), Calendar markers, Statistics (workouts, sessions, ranking by name) and streaks.
- **CARDIO-12** **Routines may include cardio activities.** The routine picker lists exercises and cardio activities in two groups; inside a run the cardio page shows the previous/next strip (ROUT-15) and Finish exercise advances (D44).
- **CARDIO-13** **Names** are unique across **all** exercises including cardio activities (EX-2). **Hide and restore:** a cardio activity is hidden with "Hide activity" and restored from **Hidden items** (listed with the exercises, marked "Cardio").
- **CARDIO-14** **Units:** the Settings row **"Distance and speed"** (km: km and km/h; mi: mi and mph; default km) is visible again; preset distance and speed follow it; stored values stay metric.
- **CARDIO-15** Backup version 3 carries cardio activities, fields and sessions (`EXPORT_FORMAT_V3.md`). Importing the owner's 3 old Stairmaster sessions is a later addition to the conversion script (Q19).

---

## C. Settings, menu and Tools after sprint 3

- **Menu:** Home, Exercises, Cardio, Routines, Tools; Settings at the bottom. (Categories is gone.)
- **Settings:** Theme; Weight; **Distance and speed**; Rest timer default; Start timer after each set; Unfinished sets; Week starts on; Import / Export; **Categories**; Hidden items.
- **Tools:** History, Calendar, Weight, **Statistics**, Import / Export.
- The swipe convention (A3) applies to every page, including pages added later.
