# Sprint 1 product summary: what the MVP does, what was decided, what's next

For the agent planning sprint 2. It covers product and design, not technology. The owner's findings from using the app are in `TEST_NOTES.md` and are not repeated here. Decision numbers (D…), assumptions (A…) and questions (Q…) refer to `DECISIONS.md`, which has the full wording.

## 1. What the MVP does

A workout log for one person's phone. Everything stays on the device: no account, no cloud, no internet access. It is dark by default with a full light theme, and it is designed to match the wireframes exactly.

**Exercises and categories**
- The user creates their own exercises; the app starts empty, with no preset library.
- Each exercise has a type: "Reps & weight" or "Reps only". The type can't change later.
- An exercise can have one optional category (e.g. Chest, Back).
- Nothing is ever deleted: exercises and categories are hidden and can be restored from Settings > Hidden items, with their history intact.
- The Exercises list is ordered by most recently trained. It shows each exercise's top set and when it was last done, with search and category filters.

**Logging an exercise**
- An exercise screen has three tabs: Log, History and Graph.
- Log has steppers for reps and weight (the numbers can also be typed), an "Add set" button, the sets of this session, a note, and the session's date and time. Past times are allowed, future ones are not.
- Sets are kept as an **unfinished exercise** (draft) as soon as they're added, so nothing is lost if the app closes. They count as a real session only after **Finish exercise**.
- Unfinished exercises are removed automatically after a number of days (default 3, adjustable 1–14). Home shows a banner for them with Resume / Save as finished / Discard.

**Rest timer**
- Starts automatically on Add set (default 1:45). It has −15 s / +15 s, reset and play/pause.
- One timer for the whole app; it keeps running when the user leaves the screen or the app.
- A sound plays at zero. When the app is in the background, a notification with sound appears instead.

**History and progress**
- Per exercise: every past session, which can be edited or deleted (with confirmation).
- A graph of max weight, volume or max reps over a date range (default the last 90 days), with "Best" and "Sessions" figures.
- Tools > History: every session across all exercises in a date range.
- Tools > Calendar: months with a marker on each training day. Tapping a day shows its summary and opens that day's history.

**Home**
- Shows the latest **workout**: sessions less than 4 hours apart form one workout.
- Four figures (exercises, sets, reps, total weight lifted) and a card per exercise.
- The workout can be shared as plain text.
- A first-run version explains the three steps and offers "Add your first exercise" or "Import a backup".

**Body measurements** (Tools > Weight)
- Body weight (required) and body fat, plus optional muscle mass, water, waist, chest and custom measurements.
- History with the change since the previous entry, and a graph.

**Backup**
- Export everything to one file the user saves wherever they like. Import shows a preview of what's in the file before anything changes.
- Importing the same file twice adds nothing the second time. Items with the same name merge instead of being duplicated.

**Settings**
- Theme (dark default, light, follow the phone).
- Weight unit (kg default, or lb; one unit for the whole app).
- Default rest time, how long unfinished exercises are kept, and first day of the week.
- Import/Export, and Hidden items.

**Quality bar met**
- Every wireframed screen and empty state was compared with the wireframes.
- Usable with TalkBack and with large text; works on narrow and wide phones.
- Dates, times and numbers follow the phone's language and region (12/24-hour clock, decimal comma).
- Stays fast with five years of history.

**Also delivered**
- The owner's five years of history from the old app (2,545 sessions) were converted and imported with a one-off conversion tool, outside the app (section 2.6).

## 2. Decisions made during the sprint

### 2.1 Product scope and principles (owner)
- **Local only, permanently** (D2). There is no cloud sync, not even planned; the backup file is the safety net.
- **Released publicly** (D17). Ads (a bottom banner) and a paid "remove ads" option come **after** the MVP (D16). Every screen keeps room for a future banner.
- **Starts empty** (D15). Preset exercises and categories come after the MVP.
- **Dark first** (D3). Light mode exists everywhere, but only dark was drawn.
- **Hide, never delete,** for exercises and categories (D8). Sessions and sets can be deleted, always after a confirmation (D9).
- **Sets count only after Finish exercise** (D7). Until then they're an unfinished exercise that is saved continuously and expires.
- **Import/Export is a dialog, not a screen** (D13). The backup uses the app's own file format (D14).

### 2.2 Decisions on behaviour (owner, during the sprint)
- **kg is the default weight unit for everyone** (D18). It is not guessed from the phone's region. TEST_NOTES 4 now asks for a per-exercise unit.
- **The app is called "Workout Tracker" for now** (D19). The final name, package id and icon are still open (Q1).
- **The steppers start from the last set** of the unfinished exercise, else of the previous session, else 0 (D21). TEST_NOTES 9 asks to go set by set instead.
- **Future dates and times can't be chosen** anywhere (D22).
- **Import merges by name** (D23, D31). Restoring a backup into an app where "Bench Press" was re-created by hand joins the two histories. Only a name clash between *different types* (reps-only vs reps & weight) is imported as a separate "Bench Press (2)".
- **The graph never squeezes its dots** (D25). With many sessions, the chart becomes scrollable sooner instead.
- **Light mode uses a darker olive for accent marks and outlines** (D26). The lime accent is unreadable on white; fills stay lime.
- **Body-fat changes are shown as whole numbers** (−2, +1), while weights keep one decimal (D28).
- **The background rest timer was built together with backup** (D29), which shortened the plan by one phase.

### 2.3 Decisions where the spec or wireframes were unclear (agent, accepted)
- **Dialogs are centred vertically,** not fixed near the top as drawn, because their height varies with text size.
- **Not built because nothing defines what it should do:** History (all)'s "More options" (⋮) button.
- **The phone's regional formats win** over the wireframes' spellings: "Sept" not "Sep", "2 Feb 2022" not "02 Feb 2022", "Sun 11 Oct" not "Sun, 11 Oct".
- **Calendar months start at the first logged month** (or the current month for a new user), through 3 months ahead.
- **The Edit exercise pencil is on all three tabs** of an exercise, though some wireframes omit it.
- **Graph defaults to the last 90 days.** The range and metric reset when the user leaves the tab; they aren't remembered.
- **Home's day label follows the latest session** of the workout (a workout past midnight shows the later day).
- **Several unfinished exercises:** the Home banner shows the one expiring soonest, plus "+N more".
- **Weight graph:** no date range (none is drawn). The change figure is measured from the first entry ever.

### 2.4 Things built that the wireframes don't show (minimal, consistent with nearby screens)
- The New category dialog; inline errors for invalid numbers and duplicate names; a "no matches" line for search.
- Typing a number into a stepper (tap the number).
- Confirmation before discarding an unfinished exercise, and before deleting a body measurement.
- Editing and deleting a body measurement (tap a history card).
- The Import preview's "12 new · 104" counts, error messages for bad files, and success messages after import and export.
- A one-line hint above the timer when background alerts may be late or are switched off.
- A recovery screen with "Try again" if the app's data can't be opened.
- A draft launch icon (the app's barbell on lime) and a dark launch screen.

### 2.5 Privacy and permission decisions
- **The rest-timer alert** uses a scheduled notification, not a permanent background service. It needs only the notification permission, plus an optional "Alarms & reminders" permission for on-time alerts. A permanent service would need Google Play review and has limits. The cost: alerts may arrive late if the user doesn't allow alarms. TEST_NOTES 7 revisits this with an ongoing countdown notification.
- **Android's automatic cloud backup is off,** so body measurements never leave the phone unless the user exports them. The downside: a lost phone loses everything since the last export. The owner hasn't confirmed this yet (Q12).
- **Permissions are requested only when needed:** notification permission on the first timer start, never at launch.

### 2.6 Old app data (owner)
Converted outside the app with a one-off tool, never built into the app. Choices made with the owner:
- Lifts were in lb and were converted to kg, rounded to the nearest 0.25 kg. Body weight was already in kg and was kept as is.
- Times were read as Central European time.
- The cardio exercise (Stairmachine, 3 sessions) was skipped: there's no duration type yet.
- Exercises only ever logged without weight became "Reps only".
- One obviously swapped reps/weight session was corrected.

## 3. Future improvement ideas not in TEST_NOTES

### 3.1 Already parked for after the MVP (owner)
- **Routines** (workout templates). The drawer already shows "Routines · Soon".
- **Cardio, time and distance exercise types.** This would also let the old app's 3 Stairmachine sessions be imported.
- **A preset exercise and category library** for new users.
- **Backup reminders** ("export every N weeks", Q6). This matters because there is no cloud copy.
- **Ads and the remove-ads purchase** (D16). The kind of purchase (one-off or subscription) is open (Q2).
- **iOS, other languages (localisation), and home-screen widgets.**
- **Swiping between the main pages** (Home, Tools, …), deferred by the owner on 2026-10-15. Swiping between an exercise's tabs is TEST_NOTES 8.

### 3.2 Gaps noticed during the sprint
- **Date and time pickers are English-only and start the week on Sunday,** even when the app is set to Monday. A technical constraint blocks localising them today; it should be revisited.
- **The graph forgets its range and metric** when the user leaves the tab. Remembering them per exercise is a small, likely-welcome change.
- **The Weight graph has no date range,** unlike the exercise graph.
- **History (all)'s "More options" button** was left out. If it should do something (e.g. share or export that range), it needs a definition.
- **Light mode was never drawn,** so it was built from the color tokens. A designed light wireframe pass would catch anything that feels off.
- **The backup file is not encrypted** and contains health data. An optional password could be considered.
- **Moving to a new phone** depends entirely on export/import (cloud backup is off). A guided "moving to a new phone" flow or stronger reminders would reduce the risk.

### 3.3 Decisions still open before a public release
- **Q1:** final app name, package id and icon. The package id can never change after the first store upload; the icon is a draft.
- **Q3:** where the privacy policy is published. A draft text exists.
- **Q4:** Google Play's current testing requirements for new developer accounts.
- **Q12:** keep Android cloud backup off?
- **Backup format document:** its import rules still describe the old naming rule instead of "merge by name". The owner updates it.
- **Real-phone checks still owed:** smooth scrolling, an audible rest alert (including silent mode), battery savers delaying alerts, and moving a backup between installs.
