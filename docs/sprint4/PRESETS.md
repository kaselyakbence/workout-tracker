# Sprint 4 preset data (draft)

Draft lists for approval. The same data is in `sprint4_presets.json` in a neutral schema (not the app's backup format). Behaviour is in `SPEC_CHANGES.md`, rules PRE-1 to PRE-13. Names are English only. Loaded items become ordinary items with no preset flag.

## Gym basics: 24 exercises in 7 categories

- **Chest** (4): Bench Press, Incline Dumbbell Press, Cable Fly, Chest Press Machine
- **Back** (4): Lat Pulldown, Seated Cable Row, Barbell Row, Deadlift
- **Shoulders** (4): Overhead Press, Dumbbell Shoulder Press, Lateral Raise, Face Pull
- **Biceps** (2): Barbell Curl, Hammer Curl
- **Triceps** (2): Triceps Pushdown, Skull Crusher
- **Legs** (6): Back Squat, Leg Press, Romanian Deadlift, Leg Curl, Leg Extension, Calf Raise
- **Abs** (2): Cable Crunch, Ab Machine

## Bodyweight: 8 exercises

- **Chest** (1): Push-Up
- **Back** (1): Pull-Up
- **Biceps** (1): Chin-Up
- **Triceps** (1): Dip
- **Legs** (2): Bodyweight Squat, Lunge
- **Abs** (2): Plank, Sit-Up

## Cardio machines: 6 activities

Fields come from the existing preset field list (Duration, Distance, Speed, Incline, Level, Calories, Heart rate).

| Activity | Fields |
| --- | --- |
| Treadmill | Duration, Distance, Speed, Incline |
| Rowing machine | Duration, Distance, Level, Calories |
| Stairmaster | Duration, Level, Calories |
| Exercise bike | Duration, Distance, Level |
| Elliptical | Duration, Level, Calories |
| Outdoor run | Duration, Distance, Heart rate |

## Routines: 4 routines

All routines use Gym basics exercises, so the Routines pack requires Gym basics.

- **Push**: Bench Press · Overhead Press · Incline Dumbbell Press · Lateral Raise · Triceps Pushdown
- **Pull**: Lat Pulldown · Seated Cable Row · Barbell Row · Face Pull · Barbell Curl
- **Legs**: Back Squat · Leg Press · Romanian Deadlift · Leg Curl · Calf Raise
- **Full body**: Back Squat · Bench Press · Barbell Row · Overhead Press · Cable Crunch

## Counts

- Exercises: 24 + 8 = 32
- Cardio activities: 6
- Routines: 4
- Categories created if missing: 7 (Chest, Back, Shoulders, Biceps, Triceps, Legs, Abs). There is no Cardio category.

## Open points

- The lists need your approval before anything is built.
- Check that bodyweight exercises can be logged without a weight (or with 0).
- Check that every cardio field above exists in the preset field list.
