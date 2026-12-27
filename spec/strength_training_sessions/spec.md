---
title: strength training sessions
author: Chris Capps
status: implemented
issues:
  - 376
  - 240 # parent
---

# Strength Training Sessions

Related intent: [`intent/strength_training_sessions/intent.md`](../../intent/strength_training_sessions/intent.md)  
Parent domain: [`spec/training_sessions/spec.md`](../training_sessions/spec.md)

## Summary

Athletes log strength work as a first-class training session. Strength sessions reuse the shared `TrainingSession` shell (date/time, optional duration, indoor/outdoor, notes, ownership) and add a `StrengthTrainingSession` record via the existing delegated-type pattern, plus a list of `StrengthTrainingExercise` rows.

Logging and editing are multi-step. The session step saves the shell and optional average heart rate. Exercises are saved on a later step through a nested resource. Outdoor strength sessions continue to weather after exercises are saved. Every strength session then continues to shoes.

Supplementary training is absorbed by strength. `SupplementaryTrainingSession` is not a delegated type.

## Outcomes (acceptance)

A signed-in user can:

1. Choose **Strength Training** when logging a new training session.
2. Enter shared session fields. Duration is optional. Indoor/outdoor defaults to **indoor** on the form (DB default stays `outdoor`).
3. Optionally enter average heart rate on the strength session.
4. After the session is saved, add one or more exercises: name, sets, reps, and either bodyweight or external weight (+ unit). The same named movement can have more than one sets/reps/weight scheme.
5. See exercises persist in the order they appear in the form; the API stores that order explicitly.
6. See strength sessions in the training sessions list with a distinct icon, title, and volume (when computable).
7. Edit exercises (add, change, reorder via form order, remove) and edit/delete their own strength sessions.
8. Not create, read, update, or delete another user’s sessions.

Out of scope:

- Tags.
- Moving average heart rate onto `TrainingSession` or a shared HR concern (HR stays on the strength sport-details row, matching running/CT).
- Changing sport type on edit (same rule as CT: disabled selector + delete-to-change copy).
- Per-set breakdowns, rest timers, RPE, laterality, supersets.
- Converting lbs ↔ kg.
- Drag-and-drop reorder (array order in the form is enough).
- Summaries / aggregation across sessions beyond the per-session volume load.
- Changing the database default for `location_type` (form-only defaults).
- GPS watch links.

Weather is a parent outdoor concern. Outdoor strength sessions use the weather step after exercises. Shoes are a parent concern and the last step for every sport. See [`spec/training_session_weather/spec.md`](../training_session_weather/spec.md) and [`spec/training_session_shoes/spec.md`](../training_session_shoes/spec.md).

---

## Domain model

### Relationship to parent `TrainingSession`

| Layer | Responsibility |
| --- | --- |
| `TrainingSession` | Ownership (`user`), `session_date`, `session_time`, `duration_seconds` (optional), `location_type`, `notes`, weather association, shoe rows |
| `StrengthTrainingSession` | Optional `average_heart_rate`; `has_many :exercises` |
| `StrengthTrainingExercise` | `name`, `sets`, `reps`, `bodyweight`, `weight`, `weight_unit`, `position` |

### Session fields

| Field | Required | Notes |
| --- | --- | --- |
| Parent `session_date` | Yes | Inherited. |
| Parent `session_time` | No | Inherited. |
| Parent `duration_seconds` | No | Optional. No duration-or-distance rule (strength has no distance). When present, parent rule still applies (integer > 0). |
| Parent `location_type` | Yes | `indoor` \| `outdoor`. Form default for this sport: `indoor`. |
| Parent `notes` | No | Free text. |
| `average_heart_rate` | No | Positive integer (bpm). |
| `exercises` | After the exercises step | A strength session can be created with zero exercises. The exercises request requires at least one. Destroyed with the session (`dependent: :destroy`). |

### Exercise fields

| Field | Required | Notes |
| --- | --- | --- |
| `id` | No | Client UUID allowed on create (local-first); DB default if omitted. |
| `name` | Yes | Free-text. Strip whitespace; reject blank. Max 100. |
| `sets` | Yes | Integer > 0. |
| `reps` | Yes | Integer > 0. |
| `bodyweight` | Yes | Boolean, default `false`. |
| `weight` | Conditional | Positive decimal; at most 1 decimal place. |
| `weight_unit` | If weight present | `lbs` \| `kg`. Existing enum (`prefix: :weight_in`). Use `validate: { allow_nil: true }` so nil is allowed when there is no weight. |
| `position` | Yes (persisted) | Integer ≥ 1. Unique per `strength_training_session_id`. |

### Load rules (bodyweight vs weight)

Per exercise, **at least one** of the following must be true:

1. `bodyweight` is `true`, or
2. `weight` and `weight_unit` are both present.

All three of these are valid:

| `bodyweight` | `weight` + units | Meaning |
| --- | --- | --- |
| `true` | absent | Bodyweight-only (push-ups, unweighted pull-ups) |
| `false` | present | Includes any external load (barbell squat) |

Invalid: `bodyweight: true` and `weight`. Invalid: `bodyweight: false` and no weight. Invalid: weight without units, or units without weight.

A **session** may mix bodyweight-only and weighted exercises. One named movement done both ways is two rows (e.g. Pull-Ups bodyweight + Pull-Ups weighted). The form groups rows that share a name into one exercise with multiple schemes; the API still stores one row per scheme.

### Order

The UI derives order from the form: exercise groups top to bottom, then schemes within a group. The payload flattens that list and assigns `position` from the flattened index + 1.

- Client **should** send `position` (1-based).
- If `position` is omitted, assign `index + 1` from the submitted array.
- Query exercises `order(:position)`.
- On update, the submitted array is the full desired collection (see API).

`position` is a real column, not only an array index.

### Volume load (computed, not stored)

Session volume is derived, never a column.

```
volume = Σ (sets × reps × weight)
```

for exercises that have a `weight`. Bodyweight-only rows (no weight) are omitted.

If those weighted rows do not all share the same `weight_unit`, do **not** emit a single total (no lbs↔kg conversion). Serializer then omits `volume_load` / `volume_load_unit` (or returns them null).

When computable:

```json
"volume_load": 1230.0,
"volume_load_unit": "lbs"
```

### Validations (summary)

**`StrengthTrainingSession`**

1. `average_heart_rate` > 0 when present.
2. Associated exercises must be valid. Child errors are copied onto the session with attributes like `exercises/0/name`.
3. Exercise positions must be unique among rows not marked for destruction.
4. `has_many :exercises, -> { order(:position) }, inverse_of: :session, dependent: :destroy, autosave: true`
5. At least one exercise is enforced on the exercises resource, not on session create or update.

**`StrengthTrainingExercise`**

1. `name` presence, max 100, strip before validate.
2. `sets` / `reps` integers > 0.
3. `weight` > 0 when present; at most 1 decimal place.
4. `weight_unit` present iff `weight` present; inclusion `lbs` / `kg`.
5. Bodyweight-or-weight rule above (`validate` on the model).
6. `position` integer ≥ 1; uniqueness scoped to `strength_training_session_id`.

**Parent** duration remains optional. Strength does not use `DurationOrDistanceValidatable`.

### Exercise name UX (not a closed enum)

Same pattern as cross-training activity: autocomplete / combobox, any string allowed.

Suggested starters (non-exhaustive):

- Squats
- Deadlifts
- Bench Press
- Overhead Press
- Pull-Ups
- Push-Ups
- Lunges
- Calf Raises
- RDLs
- Power Cleans
- Snatch

Store the string the user confirmed. There is no exercises table of canonical names.

---

## API

Session create and update live on `resources :training_sessions`. Exercises live on the nested resource `POST/PUT /api/v1/training_sessions/:training_session_id/strength-exercises`.

### Auth / ownership

Preserve existing rules (`require_login`, scope through `current_user.training_sessions`, never accept `user_id`, client UUIDs allowed).

- `kind: "strength_training"` selects `StrengthTrainingSession`. Unknown kind still 422 with pointer `#/training_session/sport_details/kind`.
- Update still cannot change `sport_details_type`. Ignore sport-details `id` / `kind` for mutation.
- Nested exercises are owned through the session; do not accept a `strength_training_session_id` from the client that points at another session.

### Session create and update

`sport_details.kind` values:

| `kind` | Model |
| --- | --- |
| `running` | `RunningTrainingSession` |
| `cross_training` | `CrossTrainingSession` |
| `strength_training` | `StrengthTrainingSession` |

Session create and update permit strength sport details `id` (create only) and `average_heart_rate`. They do not accept nested exercises or shoes.

Create example:

```json
{
  "training_session": {
    "id": "<uuid>",
    "session_date": "2026-10-03",
    "session_time": "13:58",
    "duration_seconds": 2008,
    "location_type": "indoor",
    "notes": "Calf raises felt good",
    "sport_details": {
      "id": "<uuid>",
      "kind": "strength_training",
      "average_heart_rate": 97
    }
  }
}
```

A successful create may return `sport_details.exercises` as an empty array.

### Exercises create and update

Permit each exercise: `id`, `name`, `sets`, `reps`, `weight`, `weight_unit`, `bodyweight`, `position`.

```json
{
  "exercises": [
    {
      "id": "<uuid>",
      "name": "Calf Raises",
      "sets": 3,
      "reps": 12,
      "bodyweight": true,
      "position": 1
    },
    {
      "id": "<uuid>",
      "name": "Squats",
      "sets": 3,
      "reps": 6,
      "bodyweight": false,
      "weight": 185.5,
      "weight_unit": "lbs",
      "position": 2
    }
  ]
}
```

**Create** `POST .../strength-exercises`:

- Success → 201 and `{ "exercises": [ ... ] }`.
- Session already has exercises → 409, `"Exercises already exist for this session"`. The client should PUT instead.
- Missing or blank `exercises` → 400, `"At least one exercise is required"`.
- Non-strength session → 400, `"Strength training session is required"`.

**Update** `PUT .../strength-exercises` replaces the full list:

- Rows with an existing `id` belonging to this session are updated.
- Rows with a new client UUID (or no id) are created.
- Existing exercises whose ids are **absent** from the array are destroyed.
- Re-apply `position` from the payload (or array order).
- Success → 200 and `{ "exercises": [ ... ] }`.
- Missing or blank `exercises` → 400, same detail as create.
- Non-strength session → 400, same detail as create.

Invalid exercise fields → 422 with pointers such as `#/exercises/0/name`.

### Response shape

`StrengthTrainingSessionSerializer`:

- `id`, `average_heart_rate`, `volume_load`, `volume_load_unit`, `exercises`

`StrengthTrainingExerciseSerializer`:

- `id`, `name`, `sets`, `reps`, `bodyweight`, `weight` (float), `weight_unit`, `position`

Parent `TrainingSessionSerializer` constantizes `"#{sport_details.class}Serializer"`. `sport_details_type` is `"StrengthTrainingSession"`. Show and index include the exercise list.

---

## Frontend

### Routes / pages

- Create session: `/training-sessions/new`
- Edit session: `/training-sessions/:id/edit`
- Strength exercises: `/training-sessions/:id/exercises`
- Weather (outdoor only): `/training-sessions/:id/weather`
- Shoes: `/training-sessions/:id/shoes`

After a successful strength session save, the app navigates to the exercises step. After exercises save, outdoor sessions go to weather and indoor sessions go to shoes. After weather save or skip, the session continues to shoes.

If the user opens the exercises route for a non-strength session, the app toasts that strength exercises are only available for strength training sessions and redirects to edit.

### Types (`useTrainingSessions.ts`)

```ts
type StrengthTrainingExercise = {
  id: string;
  name: string;
  sets: number;
  reps: number;
  bodyweight: boolean;
  weight: number | null;
  weight_unit: 'lbs' | 'kg' | null;
  position: number;
};

type StrengthTrainingSession = {
  id: string;
  average_heart_rate: number | null;
  volume_load: number | null;
  volume_load_unit: 'lbs' | 'kg' | null;
  exercises: StrengthTrainingExercise[];
};

type SportDetailsType =
  | 'RunningTrainingSession'
  | 'CrossTrainingSession'
  | 'StrengthTrainingSession';
```

Discriminate on `sport_details_type`. `formatSportName` maps `StrengthTrainingSession` → `"Strength Training"`.

### Session form

1. Strength Training is enabled on `SportSelectorField` (`value: 'strength_training'`).
2. Discriminated Zod union includes a strength branch: shared date/time/notes/duration (duration optional; **no** duration-or-distance refine) and optional positive `average_heart_rate`.
3. `StrengthFields` shows average heart rate only. Distance, pace, elevation, cadence, activity, and exercises are hidden.
4. Submit: `kind: 'strength_training'`; mint UUIDs for the session and sport details.
5. Edit: prefill session fields; sport selector disabled.
6. **Location defaults (form only)**
   - New running session: `outdoor`.
   - New strength or cross training: `indoor`.
   - Sport-change reset sets `indoor_or_outdoor` to that sport’s default.

### Exercises form

1. Title: Strength Exercises. At least one exercise is required.
2. Each exercise group has a name and one or more schemes (sets, reps, bodyweight or weight + unit). **Add Exercise** adds a group. **Add Set(s)** adds a scheme to that group.
3. On edit, persisted rows are grouped by `name` in position order.
4. Submit flattens groups into API rows, mints UUIDs for new schemes, and sends `position` from the flattened index + 1. Bodyweight schemes send `weight` and `weight_unit` as `null`.
5. `POST` when the session has no exercises; `PUT` when it does.
6. **Back to edit training session** returns to the session step without saving exercises.

Exercise name uses `StrengthTrainingExerciseNameField` with the suggestion list. Weight row: bodyweight toggle; number + unit (`lbs` / `kg`) when load is entered. Toggling bodyweight hides weight + unit.

### List card

1. Icon: `Dumbbell` in the existing circular badge (`TrainingSessionSportIcon`).
2. Title: `Indoor Strength Training` / `Outdoor Strength Training` via `getTrainingSessionTitle` + `formatSportName`.
3. Numeric column: `volume_load` + `volume_load_unit` when present; else duration; if both, volume primary and duration secondary.
4. Metric chips: HR when present. No elevation/cadence.
5. Edit/delete unchanged.

### Empty / copy

Shared empty state and generic toasts. No strength-only empty list.

### Design

Follow [`.agents/skills/design/SKILL.md`](../../.agents/skills/design/SKILL.md): semantic tokens, numeric column `font-numeric`, labels secondary to values, default submit / outline cancel. Exercise rows align columns (sets, reps, bodyweight, weight, units) with a trailing remove action.

---

## Seeds & fixtures

`backend/db/seeds/training_sessions.csv` includes `sport=strength_training` rows. Exercises live in `backend/db/seeds/strength_training_exercises.csv` (`id`, `training_session_id`, `name`, `sets`, `reps`, `weight`, `weight_unit`, `bodyweight`, `position`).

1. Branch on `strength_training` like running/CT.
2. Build `StrengthTrainingSession` with `average_heart_rate` from the CSV; UUID via `seed_id("strength_training_session", row["id"])`.
3. Attach exercises whose `training_session_id` matches the strength session seed id. Exercise UUIDs use `seed_id("strength_training_exercise", row["id"])`.

Factories: `:strength_training` on `TrainingSession` sets `location_type: indoor`. A bare `:strength_training_session` can exist with no exercises. Exercise traits are added when a spec needs a persisted list.

---

## Tests

### Backend

- Exercise model: name/sets/reps; weight 1 decimal; units if weight; bodyweight-only; weighted-only; invalid neither; position uniqueness per session.
- Session model: HR bounds; exercise validity and unique positions; volume omits bodyweight-only; volume nil when units mixed; exercises destroyed with session; ordered by position. Session create/update does not require exercises.
- Session request: create strength with no exercises; create unknown kind still 422; index includes strength for current user only; show/update/destroy ownership 404; update cannot change kind.
- Exercises request: create happy path; create with zero exercises → 400; create when exercises already exist → 409; non-strength → 400; PUT replaces the exercise list (add/remove/reorder); nested error pointer for invalid exercise.
- Serializer: exercises + volume fields.

---

## Decisions locked in this spec

1. **API kind** is `strength_training`, not `strength`.
2. **At least one exercise** is required on the exercises resource and UI, not on session create.
3. **Mixed load** is per session. The form groups schemes under a name; persistence is still one row per scheme.
4. **Volume** uses external weight only; mixed units → no combined total.
5. **Exercise PUT** is replace-by-full-list (destroy omitted ids).
6. **HR** stays on `StrengthTrainingSession`.
7. **Indoor default** is form-only; also applied to cross training when selecting that sport.
8. Exercises use a nested resource at `/strength-exercises`. Session create/update do not nest the exercise list.
