# Training Sessions

Users can view, log (create), edit, and delete their own training sessions. Sessions share a common shell and diverge by sport via delegated types.

## Supported sports (status)

| Sport | Status |
| --- | --- |
| Running (`RunningTrainingSession`) | Implemented end-to-end (API + UI) |
| Cross training (`CrossTrainingSession`) | Implemented end-to-end (API + UI). Details: [`spec/cross_training_sessions/spec.md`](../cross_training_sessions/spec.md) |
| Strength (`StrengthTrainingSession`) | Implemented end-to-end (API + UI). Details: [`spec/strength_training_sessions/spec.md`](../strength_training_sessions/spec.md) |

Future specific sports (e.g. cycling, swimming) may be added as additional delegated types. Until then, non-run work that is not strength is logged as cross training.

## Shared session fields

Every training session has:

- `session_date` (required) and optional `session_time`
- Optional `duration_seconds` (stored in seconds; displayed as S, SS, M:SS, MM:SS, H:MM:SS, or HH:MM:SS). Duration is **not** always required: running and cross training allow **duration or distance** (at least one). Strength has no distance; duration is optional. Strength exercises are collected on a later step; see [`spec/strength_training_sessions/spec.md`](../strength_training_sessions/spec.md).
- `location_type`: `indoor` \| `outdoor`. Database default remains `outdoor`. Form defaults: running → outdoor; cross training and strength → indoor.
- Optional weather when `location_type` is `outdoor`: temperature and unit, humidity, and conditions. Weather is collected on a later step. Details: [`spec/training_session_weather/spec.md`](../training_session_weather/spec.md). Indoor sessions do not keep weather.
- Optional notes
- Zero or more shoes. Shoes are collected on the last step. Any sport can carry them. A session with none is valid. Details: [`spec/training_session_shoes/spec.md`](../training_session_shoes/spec.md).
- Belongs to a user (ownership enforced on all API actions)

### Future (specified, not implemented)

- Links to GPS watch data

## Validations

- Parent `duration_seconds`, when present, must be an integer **> 0**
- Most sport-specific numerics must be **> 0** when present
- **Elevation gain** may be **≥ 0** (non-negative) when present. Running and cross training share this rule, plus an `elevation_unit` of `ft` or `m` that is required when a gain is present, through `ElevationGainValidatable`. The app does not convert between units.
- Sport-specific rules live on the delegated models (see sport specs)
- Shoe rows follow the rules in [`spec/training_session_shoes/spec.md`](../training_session_shoes/spec.md). The app does not convert `mi` and `km`.
- Session update rechecks existing shoe rows against the new date, distance, and distance unit. Details: [`spec/training_session_shoes/spec.md`](../training_session_shoes/spec.md).

## Data model

`TrainingSession` uses ActiveRecord `delegated_type :sport_details` for:

- `RunningTrainingSession`
- `CrossTrainingSession`
- `StrengthTrainingSession`

Weather is a separate `Weather` model associated to the parent session (`has_one :weather`). The table is `training_session_weathers`. Columns, validation, API, form, card, and seeds are specified in [`spec/training_session_weather/spec.md`](../training_session_weather/spec.md).

Shoes are `TrainingSessionShoe` rows on the parent session (`has_many`). Running, cross training, and strength share that table. Columns, validation, API, form, card, and seeds are specified in [`spec/training_session_shoes/spec.md`](../training_session_shoes/spec.md). The closet itself is specified in [`spec/running_shoes/spec.md`](../running_shoes/spec.md).

## Logging and editing flow

Create and edit are multi-step. The first step saves the session shell (date, time, duration, sport, location, notes, and sport-specific fields except strength exercises). Weather, strength exercises, and shoes are saved on later steps. Session create and update do not accept shoe rows.

After the session step succeeds:

| Sport | Location | Next step |
| --- | --- | --- |
| Strength | Indoor | `/training-sessions/:id/exercises`, then shoes after exercises save |
| Strength | Outdoor | `/training-sessions/:id/exercises`, then weather after exercises save, then shoes |
| Running or cross training | Indoor | `/training-sessions/:id/shoes` |
| Running or cross training | Outdoor | `/training-sessions/:id/weather`, then shoes after weather save or skip |

The weather step can be skipped. Skipping weather continues to shoes and does not write weather. The shoes step can be skipped. Skipping shoes continues to the training sessions list and does not write shoe rows. Switching an outdoor session to indoor on the session step destroys any existing weather row.

Edit starts at `/training-sessions/:id/edit` and walks the same later steps. The card has no menu into a later step.

## API

Shared resource: `POST/GET/PUT/DELETE /api/v1/training_sessions` (scoped to the current user). Create and update persist the session shell and sport details. They do not accept nested weather, strength exercises, or shoes.

- **Create** uses `sport_details.kind` to instantiate the delegated type:
  - `running` → `RunningTrainingSession`
  - `cross_training` → `CrossTrainingSession`
  - `strength_training` → `StrengthTrainingSession`
  - Unknown kind → validation error (422) with pointer `#/training_session/sport_details/kind`
- **Update** does **not** change sport type. The persisted `sport_details_type` selects which attributes are applied; client-supplied `kind` / sport-details `id` are ignored for mutation. Update may also send `confirm_shoe_retirement_updates`. See [`spec/training_session_shoes/spec.md`](../training_session_shoes/spec.md).
- Clients may supply UUIDs for the session and sport details on create (local-first ready). Weather, exercise, and shoe UUIDs are supplied on their nested resources.
- Show and index include `weather` (`null` when the session has no weather row), `shoes` (an empty array when the session has none), and, for strength, `sport_details.exercises`.

Nested resources:

- `POST/PATCH /api/v1/training_sessions/:id/weather` — [`spec/training_session_weather/spec.md`](../training_session_weather/spec.md)
- `POST/PUT /api/v1/training_sessions/:id/strength-exercises` — [`spec/strength_training_sessions/spec.md`](../strength_training_sessions/spec.md)
- `POST/PUT /api/v1/training_sessions/:id/shoes` — [`spec/training_session_shoes/spec.md`](../training_session_shoes/spec.md)

## UI

- List, create, and edit share routes under `/training-sessions`
- Create: `/training-sessions/new`
- Edit session: `/training-sessions/:id/edit`
- Strength exercises: `/training-sessions/:id/exercises`
- Weather: `/training-sessions/:id/weather`
- Shoes: `/training-sessions/:id/shoes`
- Sport selector on create; on edit the sport is disabled with copy explaining the user must delete and recreate to change sport
- Sport-specific fields are conditional (running vs cross training vs strength panels). Strength session fields are average heart rate only; exercises are a separate form.
- Shoes are the last step, for every sport. The step starts with no rows. The session card lists the saved shoes under the sport badge.

## Related specs

- [`spec/training_session_weather/spec.md`](../training_session_weather/spec.md) — optional outdoor temperature, humidity, and conditions.
- [`spec/training_session_shoes/spec.md`](../training_session_shoes/spec.md) — shoes worn on a session, optional mileage, and the last log/edit step.
- [`spec/running_training_sessions/spec.md`](../running_training_sessions/spec.md)
- [`spec/cross_training_sessions/spec.md`](../cross_training_sessions/spec.md) — activity required; optional distance / HR / elevation with units; duration-or-distance. Elevation unit is shared with running via `ElevationGainValidatable`.
- [`spec/strength_training_sessions/spec.md`](../strength_training_sessions/spec.md) — exercises (name, sets, reps, bodyweight or weight); optional duration and HR; computed volume load. Supplementary training is absorbed by strength.
- [`spec/running_shoes/spec.md`](../running_shoes/spec.md) — the closet. The shown first-used date, latest-used sort, retirement floor, and delete block read the shoe rows defined in the shoes spec.
