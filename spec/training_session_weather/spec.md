---
title: training session weather
author: Chris Capps
status: implemented
issue: 380
---

# Training session weather

Related intent: [`intent/training_session_weather/intent.md`](../../intent/training_session_weather/intent.md)

## Summary

An outdoor training session can record optional weather: temperature with a unit, humidity, and a free-form conditions string. After the session is saved, outdoor sessions continue to a weather step, then to shoes. The training session card shows whatever was saved. Indoor sessions do not record weather.

`TrainingSession` has `has_one :weather, dependent: :destroy`. The model is `Weather`; the table is `training_session_weathers`. Weather is written through a nested resource, not through session create or update.

## Outcomes (acceptance)

A signed-in user can:

1. Enter an optional temperature, humidity, and conditions on the weather step after logging or editing an outdoor session.
2. Leave all three blank, or skip the weather step, and continue to shoes with no weather row.
3. See saved weather on the training session card, in the order conditions, temperature, humidity.
4. Edit weather on an existing outdoor session, including clearing it.
5. Change an outdoor session to indoor and have its weather row removed.
6. Choose a default temperature unit of `f` or `c` in Settings. New outdoor weather forms open with that unit. Sessions already saved keep the unit they were stored with.

Out of scope:

- Weather for indoor sessions.
- Converting a stored temperature between `f` and `c`.
- Rewriting conditions to a canonical string.

---

## Domain model

`Weather` belongs to `TrainingSession`. The session id is unique. Primary key is a string UUID. The client may supply it on create; the database supplies one when the request omits it. Destroying the session destroys the weather row.

| Field | Type | Required | Allowed values |
| --- | --- | --- | --- |
| `temperature` | decimal, precision 4, scale 1 | No | One decimal place, including negative and zero |
| `temperature_unit` | string | Only when `temperature` is present | `f`, `c` |
| `humidity` | integer | No | 0 through 100 |
| `conditions` | string | No | Free text, stored trimmed and otherwise as typed |

`temperature` stays decimal 4,1 so a Celsius value can keep one decimal place. `humidity` is an integer. There is no database default on `temperature_unit`. A row with humidity or conditions and no temperature stores `temperature_unit` as null.

The user-setting default `f` is the form default for a new weather step. It is not stamped onto a weather row that has no temperature.

### When a row exists

A weather row exists only when at least one of `temperature`, `humidity`, or `conditions` is present after trimming `conditions`.

- An outdoor weather create with all three blank does not create a row and returns 204.
- A weather update that clears all three destroys the existing row and returns 204.
- Saving the session with `location_type` `indoor` destroys any existing weather row.
- A temperature unit without a temperature does not create a row and is not stored.
- A temperature without `f` or `c` is invalid.

No other normalization. `"Sunny"` and `"sunny"` both persist as entered.

---

## API

Weather is a nested resource on the training session. Session create, update, show, and index do not accept a weather payload. Show and index include the association.

```json
"weather": {
  "id": "<uuid>",
  "temperature": 72.0,
  "temperature_unit": "f",
  "humidity": 88,
  "conditions": "Sunny"
}
```

The key is `null` when the session has no weather row. `temperature` is a number or `null`. `humidity` is an integer or `null`. `conditions` is a string or `null`.

### Create

`POST /api/v1/training_sessions/:training_session_id/weather`

Permit `id`, `temperature`, `temperature_unit`, `humidity`, and `conditions`. A missing `id` is fine.

- Success with at least one weather value → 201 and `{ "weather": { ... } }`.
- All three values blank → 204, no row created.
- Indoor session → 400, `"Weather cannot be logged for indoor training sessions"`.
- Weather already present → 409, `"Weather already exists for training session"`. The client should PATCH instead.
- Invalid temperature, unit, or humidity → 422 with pointers such as `#/weather/temperature`.

### Update

`PATCH /api/v1/training_sessions/:training_session_id/weather`

Permit `temperature`, `temperature_unit`, `humidity`, and `conditions`. Client-supplied weather `id` is not accepted.

- Success with at least one weather value → 200 and `{ "weather": { ... } }`.
- All three values blank → destroy the row and return 204.
- No weather row → 404.
- Indoor session → 400, same detail as create.
- Invalid fields → 422 with the same `#/weather/<field>` pointers.

Ownership is scoped through `current_user.training_sessions`. Another user’s session, or an unknown id, is 404.

---

## Frontend

### Weather step

Route: `/training-sessions/:id/weather`. Title: Weather Conditions.

The session step does not collect weather. After a successful session save:

- Strength sessions go to the exercises step first. An outdoor strength session then continues to weather.
- Outdoor running and cross training go to weather.
- Indoor non-strength sessions go to shoes.

If the user opens the weather route for an indoor session, the app toasts that weather is not available for indoor sessions and redirects to edit.

`WeatherFields` renders temperature, humidity, and conditions.

| Field | Control | Rules |
| --- | --- | --- |
| Temperature | Number | Optional. At most one decimal place. |
| Temperature unit | Single-select, `f` or `c` | On create, the user setting. On edit, the stored unit. A null stored unit stays empty. Required only when temperature is entered. |
| Humidity | Integer | Optional. 0 through 100. |
| Conditions | Text with suggestions | Optional. Suggestions: `Rainy`, `Windy`, `Foggy`, `Snowy`, `Partly Cloudy`, `Cloudy`, `Sunny`. Any other string is allowed. |

The suggestion list is the full set offered in the control. The submitted string is not rewritten to one of those values.

Submit uses `POST` when the session has no weather and `PATCH` when it does. Create sends a client UUID. The payload always includes the three weather values; the API decides whether to persist or skip a row. After save, the user continues to `/training-sessions/:id/shoes`.

**Skip and continue** goes to the shoes step without writing weather. **Back to edit training session** returns to the session step.

### Training session card

Weather sits on the same row as `TrainingSessionCardMetricsRow`, aligned to the opposite end of that row. The row still renders when the session has weather and no heart rate, elevation, or cadence.

Each piece renders only when its value is present, always in this order:

1. Conditions.
2. Temperature, after the Lucide `thermometer` icon, with the number and its unit (`72°F` or `22.5°C`).
3. Humidity, after the Lucide `droplet` icon, with the number and `%`.

Conditions use one icon when the stored string matches. Matching is case-insensitive, trims first, and uses the first hit in this order:

| Rule | Icon |
| --- | --- |
| Contains `rain` | `cloud-rain` |
| Contains `wind` | `wind` |
| Contains `fog` | `cloud-fog` |
| Contains `snow` | `cloud-snow` |
| Equals `Partly cloudy` | `cloud-sun` |
| Contains `cloud` | `cloudy` |
| Contains `sun` | `sun` |

A match shows the icon only. The accessible name is the stored string. Any other string shows that text.

Temperature and humidity use accessible names that include the value and unit, in the same way the other metrics on the row name heart rate, elevation, and cadence.

---

## Seeding

`training_sessions.csv` has a `temperature_unit` column immediately after `temperature`. Existing numeric temperatures are Fahrenheit, so those cells are `f`. Leave `temperature_unit` blank when temperature is blank.

For each outdoor row, create a `Weather` row when at least one of `temperature`, `humidity`, or `conditions` is present. Copy `temperature_unit` when temperature is present. Skip weather columns on indoor rows.

---

## Related specs

- [`spec/training_sessions/spec.md`](../training_sessions/spec.md) — parent session and multi-step log/edit flow. Weather is a parent association, shared by every sport.
- [`spec/training_session_shoes/spec.md`](../training_session_shoes/spec.md) — last log/edit step after weather.
- [`spec/user_settings/spec.md`](../user_settings/spec.md) — `default_temperature_unit`.
