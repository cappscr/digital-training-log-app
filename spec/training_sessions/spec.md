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
- Zero or more shoes. Details are in [Shoes](#shoes). Any sport can carry them. A session with none is valid.
- Belongs to a user (ownership enforced on all API actions)

### Future (specified, not implemented)

- Links to GPS watch data

## Validations

- Parent `duration_seconds`, when present, must be an integer **> 0**
- Most sport-specific numerics must be **> 0** when present
- **Elevation gain** may be **≥ 0** (non-negative) when present. Running and cross training share this rule, plus an `elevation_unit` of `ft` or `m` that is required when a gain is present, through `ElevationGainValidatable`. The app does not convert between units.
- Sport-specific rules live on the delegated models (see sport specs)
- Shoe rows follow the rules in [Shoes](#shoes). The app does not convert `mi` and `km`.

## Data model

`TrainingSession` uses ActiveRecord `delegated_type :sport_details` for:

- `RunningTrainingSession`
- `CrossTrainingSession`
- `StrengthTrainingSession`

Weather is a separate `Weather` model associated to the parent session (`has_one :weather`). The table is `training_session_weathers`. Columns, validation, API, form, card, and seeds are specified in [`spec/training_session_weather/spec.md`](../training_session_weather/spec.md).

## Logging and editing flow

Create and edit are multi-step. The first step saves the session shell (date, time, duration, sport, location, notes, and sport-specific fields except strength exercises). Weather and strength exercises are saved on later steps.

After the session step succeeds:

| Sport | Location | Next step |
| --- | --- | --- |
| Strength | Indoor | `/training-sessions/:id/exercises` |
| Strength | Outdoor | `/training-sessions/:id/exercises`, then weather after exercises save |
| Running or cross training | Indoor | Training sessions list |
| Running or cross training | Outdoor | `/training-sessions/:id/weather` |

The weather step can be skipped. Switching an outdoor session to indoor on the session step destroys any existing weather row.

Shoes are `TrainingSessionShoe` rows on the parent session, not on a sport-details row. Running, cross training, and strength share that table. The closet itself is specified in [`spec/running_shoes/spec.md`](../running_shoes/spec.md).

## API

Shared resource: `POST/GET/PUT/DELETE /api/v1/training_sessions` (scoped to the current user). Create and update persist the session shell and sport details. They do not accept nested weather or strength exercises.

- **Create** uses `sport_details.kind` to instantiate the delegated type:
  - `running` → `RunningTrainingSession`
  - `cross_training` → `CrossTrainingSession`
  - `strength_training` → `StrengthTrainingSession`
  - Unknown kind → validation error (422) with pointer `#/training_session/sport_details/kind`
- **Update** does **not** change sport type. The persisted `sport_details_type` selects which attributes are applied; client-supplied `kind` / sport-details `id` are ignored for mutation.
- Clients may supply UUIDs for the session and sport details on create (local-first ready). Weather, exercise, and shoe UUIDs are supplied on their nested resources.
- Show and index include `weather` (`null` when the session has no weather row) and, for strength, `sport_details.exercises`.

Nested resources:

- `POST/PATCH /api/v1/training_sessions/:id/weather` — [`spec/training_session_weather/spec.md`](../training_session_weather/spec.md)
- `POST/PUT /api/v1/training_sessions/:id/strength-exercises` — [`spec/strength_training_sessions/spec.md`](../strength_training_sessions/spec.md)
- Shoe rows are nested on the parent `training_session`, not inside `sport_details`. The submitted `shoes` array is the complete collection. Rows missing from the array are destroyed. An empty array clears every shoe. Omitting `shoes` on update leaves them unchanged.

## UI

- List, create, and edit share routes under `/training-sessions`
- Create: `/training-sessions/new`
- Edit session: `/training-sessions/:id/edit`
- Strength exercises: `/training-sessions/:id/exercises`
- Weather: `/training-sessions/:id/weather`
- Sport selector on create; on edit the sport is disabled with copy explaining the user must delete and recreate to change sport
- Sport-specific fields are conditional (running vs cross training vs strength panels). Strength session fields are average heart rate only; exercises are a separate form.
- Shoes are the last step of the log form, for every sport. The step starts with no rows. The session card lists the saved shoes under the sport badge.

## Shoes

Related intent: [`intent/associate_shoes_to_training_session/intent.md`](../../intent/associate_shoes_to_training_session/intent.md)

A signed-in user can record which shoes they wore on a session. Zero rows is valid. One shoe appears once. The same pair can be on many sessions. Per-step workout shoes, unit conversion, creating a shoe from this form, and lifetime mileage on the Gear page are out of scope.

### TrainingSessionShoe

`TrainingSession` has many `TrainingSessionShoe` rows, ordered by `position`, destroyed with the session. `RunningShoe` has many of those rows. The foreign key to the shoe is restrictive: deleting a shoe that still has a row fails. Deleting the session deletes the rows, which can make the shoe deletable again. Destroying a user destroys sessions first, and those rows, then shoes.

Primary key is a string UUID. The client may send one on create. The database default fills it when the request omits it.

| Column | Type | Required | Notes |
| --- | --- | --- | --- |
| `running_shoe_id` | string | Yes | A shoe owned by the session's user. Unique per session |
| `distance` | decimal (5, 2) | No | Greater than 0 when present. Same rule as a session distance |
| `distance_unit` | string | With distance | `mi` or `km`. Required when `distance` is present. Must match the session distance unit |
| `position` | integer | Yes | 1-based form order. Unique per session |

Index the session, the shoe, and the unique pair.

A row with no distance stores a null unit. A session with no distance cannot have a row that has one. Running and cross training distance live on the sport-details row. Strength has no distance, so its shoe rows omit distance.

The sum of the shoe distances that are present is less than or equal to the session distance. Rows with no distance add nothing. The remainder of the session can be uncovered. Compare the numbers only after the units match. Do not convert.

A shoe can be chosen when `date_retired` is null, or when `date_retired` is on or after `session_date`. `date_first_used` does not exclude a shoe. The same check runs on save, including when the session date changes. Another user's shoe, or an id that is not a shoe, is invalid. A typed brand or model that is not a saved shoe id is invalid.

### Request and response

Permit `shoes` as an array of `id`, `running_shoe_id`, `distance`, `distance_unit`, and `position`. Do not permit a session id or a user id on the row.

```json
"shoes": [
  {
    "id": "<uuid>",
    "running_shoe_id": "<uuid>",
    "distance": "6.2",
    "distance_unit": "mi",
    "position": 1
  }
]
```

The client sends `position` from the field array, starting at 1. When `position` is omitted, use the array index plus 1.

422 pointers:

- `#/training_session/shoes/0/running_shoe_id` when the shoe is missing, not the user's, already on this session, or retired before `session_date`.
- `#/training_session/shoes/0/distance` and `#/training_session/shoes/0/distance_unit` for the distance rules.
- `#/training_session/shoes` when the sum exceeds the session distance, or any row has a distance and the session does not.

The response includes each row with the shoe's brand, model, and nickname so the card can render without a second request. Order by `position`.

```json
"shoes": [
  {
    "id": "<uuid>",
    "running_shoe_id": "<uuid>",
    "distance": "6.2",
    "distance_unit": "mi",
    "position": 1,
    "brand": "Nike",
    "model": "Pegasus 41",
    "nickname": "Volt"
  }
]
```

Saving a session does not write `running_shoes.date_first_used`. The Gear page derives the shown date from the stored column and these rows. See [`spec/running_shoes/spec.md`](../running_shoes/spec.md).

### Form

The log form gains one step after the sport fields. It is the last step for running, cross training, and strength. The step is titled Shoes. It opens with no rows, which is a valid session.

Each row is a shoe already in the closet. The autocomplete lists the user's shoes that were active on the session date: `date_retired` is null, or `date_retired` is on or after that date. The label is brand and model, plus the nickname when it is present. Free text does not submit. Add shoe appends a row, in the same way Add Exercise appends an exercise. Each row can be removed. The same shoe cannot be added twice.

When the session has a distance, the row has an optional distance field and shows the session's unit. The user does not pick a different unit. When the session has no distance, the row has no distance field.

An empty closet leaves the autocomplete empty. The step can still be saved with no rows. This form does not create a shoe.

Edit loads the saved rows in `position` order, including a session that was saved with none. Changing the session date rechecks the shoes against that date.

### Card

When the session has shoe rows, list them on the training session card. Each row uses the Lucide `SportShoe` icon, then brand and model, the nickname when present, and the row distance with its unit when present. A row with no distance omits the mileage. A session with no shoes adds nothing to the card. The sport badge is unchanged. `SportShoe` remains the running badge, and it is also the icon on these rows.

## Related specs

- [`spec/training_session_weather/spec.md`](../training_session_weather/spec.md) — optional outdoor temperature, humidity, and conditions.
- [`spec/running_training_sessions/spec.md`](../running_training_sessions/spec.md)
- [`spec/cross_training_sessions/spec.md`](../cross_training_sessions/spec.md) — activity required; optional distance / HR / elevation with units; duration-or-distance. Elevation unit is shared with running via `ElevationGainValidatable`.
- [`spec/strength_training_sessions/spec.md`](../strength_training_sessions/spec.md) — exercises (name, sets, reps, bodyweight or weight); optional duration and HR; computed volume load. Supplementary training is absorbed by strength.
- [`spec/running_shoes/spec.md`](../running_shoes/spec.md) — the closet. The shown first-used date, retirement floor, and delete block read the shoe rows defined here.
