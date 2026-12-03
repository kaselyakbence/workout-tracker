# Home "last workout" misses a late-saved exercise: investigation brief

Rule IDs: **FIX-58** and **HOME-1 to HOME-5** in `SPEC_CHANGES.md` (sprint 8). This is phase **Y1** of `SPRINT8_PLAN.md`: investigate and report only. Found on the device by the owner on 3 Dec 2026, on version 0.7.0.

---

## INSTRUCTION TO THE CODING AGENT (read this first)

**This is an investigation task. Do not fix anything yet.**

1. Find out **why** Home shows what it shows (section 2). Read the code and the data model. Do not guess.
2. Write a **feedback report** in the format of section 4 and send it to me.
3. **Stop and wait for my answer.** Do not propose a fix in the same message, do not change production code, do not open a pull request. I will decide on the fix after I have read your report.
4. You may add a local test that reproduces the problem (section 3) to prove the cause. Keep it on a scratch branch or uncommitted. It must not be merged.
5. Separate **facts** (with file and line, or with the data you looked at) from **guesses**. If you cannot confirm something, say so.

If anything in this brief contradicts the code (a name, a table, a screen), the code wins. Tell me where they differ.

---

## 1. What the owner saw

On Mon 30 Nov 2026 he did his usual **Pull** routine. He forgot to save the last exercise in time. Later the same day he added it from the **draft** function.

- **History** shows all of that day's entries correctly, with the late one at **19:28**.
- **Calendar** shows 30 Nov as "Routine **Pull**", **7 exercises · 24 sets**. Correct.
- **Home** ("YOU LAST WORKED OUT", "Yesterday, Mon 30 Nov 2026") shows only the late entry:
  - stats row: **1 exercise, 0 sets, 0 reps, 0 kg lifted**
  - one card: **Incline walking** (a cardio activity), 19:28, Duration 20:00, Speed 4.8 km/h, Incline 15 %
  - a "Routine **Pull**" label above the card
  - the other six exercises (the earlier ones were saved around 14:38 and 14:58) are missing from the card list and from the stats.

Entries that day (from History and Calendar): Incline walking (19:28, cardio), Kettlebell Halo (14:58), Pectoral Fly Deltoid (14:38), Biceps Cable Curl, Low Row, Scott Curler, Lat Pulldown.

Two facts to keep in mind:
- Home still shows the routine name for the late entry. So the late entry **does carry the routine link**, and Calendar uses it to count it.
- The gap between 14:58 and 19:28 is more than four hours.

## 2. What the owner wants (target behaviour)

- **HOME-1. Membership comes from the routine link, never from time.** An exercise started from a routine belongs to that routine's workout. Saving it later (from a draft, hours or days later) does not change that.
- **HOME-2. Home shows the whole workout.** When the most recent workout belongs to a routine, Home's "last workout" shows **all** the entries of that routine workout, in the same order as History, and the stats row (exercises, sets, reps, kg lifted) counts all of them. Here that would be 7 exercises and the 24 sets.
- **HOME-3. Home, Calendar and History must agree** on which entries make up a workout. If they use different rules today, name each rule in your report.
- **HOME-4. A late save does not reopen anything.** Adding the entry later must not reopen a finished routine workout, start a second one, ask a question, or change the streak.
- **HOME-5. Entries with no routine** keep working as they do today until your report says what that rule is. Do not change it.
- Out of scope for now: attaching an existing standalone entry to a routine afterwards.

## 3. Data to reproduce

Use a test database or a pure-function test, whichever is closer to how Home builds its data.

- One routine "Pull". One routine run on Mon 30 Nov 2026.
- Six strength entries from that run, timestamps between 14:00 and 15:30 (24 sets in total across the whole day, as Calendar shows).
- One cardio entry (Incline walking: 20:00, 4.8 km/h, 15 %) started from the same routine run, **resumed from a draft** and saved at 19:28.
- "Now" = Tue 1 Dec 2026, so that Home says "Yesterday".

Expected on Home after the fix (phase Y2): 7 exercises, 24 sets, all seven entries listed.
Observed: 1 exercise, 0 sets, only Incline walking.

## 4. Report format (what I want back)

1. **Where Home decides.** The function or query that builds "last workout", with file and line.
2. **The exact rule**, in words: how it picks the entries (newest entry only? time gap? time window? calendar day? routine run id?), with the threshold values if any.
3. **Why this case fails.** Walk the data in section 3 through that rule, step by step.
4. **How a draft saved later is stored.**
   - Which timestamp it gets (start, last set, finish, or the time you pressed save).
   - Whether it keeps the routine run id, or gets a new one.
   - What "Reset to start" in the date and time dialog (DT-2) changes.
   - Whether a finished routine run is touched when a draft is saved into it.
5. **What Calendar and History use** to group entries, and how that differs from Home.
6. **Other places with the same question.** For each, say which rule it uses and whether the late entry would be handled correctly: the stats row, the routine "in progress" banner, the routine's finished or progress state, the streak and its 12-week dots, the Statistics screen, the reminder conditions (REM-4), the backup export.
7. **Does it happen without a draft?** Does Home break the same way when an entry is only saved a long time after the others, by any route, or only for resumed drafts?
8. **Confidence and open questions.** What you verified, what you could not, and what you need from me.

Do not include a fix proposal. I will ask for one after I have read this.
