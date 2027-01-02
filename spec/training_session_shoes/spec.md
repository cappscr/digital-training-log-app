---
title: training session shoes
author: Chris Capps
status: in-progress
issue: 616
---

# Training session shoes

Related intent: [`intent/associate_shoes_to_training_session/intent.md`](../../intent/associate_shoes_to_training_session/intent.md)

## Summary

A signed-in user can record which shoes they wore on a training session. After the earlier create/edit steps, every sport continues to a shoes step. Zero rows is valid. One shoe appears once. The same pair can be on many sessions. The training session card shows whatever was saved.

`TrainingSession` has many `TrainingSessionShoe` rows. Shoes are written through a nested resource, not through session create or update. The closet itself is specified in [`spec/running_shoes/spec.md`](../running_shoes/spec.md).

## Outcomes (acceptance)

A signed-in user can:

1. Reach a shoes step at the end of logging or editing a session, for every sport.
2. Leave the step with no shoes, or skip it, and finish the session.
3. Add one or more closet shoes, with optional mileage when the session has a distance.
4. See saved shoes on the training session card.
5. Edit shoes on an existing session, including a session that was saved with none.
6. Have Gear first-used and latest-used dates follow these associations.

Out of scope:

- Per-step workout shoes.
- Converting mileages between units.
- Creating a shoe from the shoes form.
- Lifetime mileage on the Gear page.
- A card menu into the shoes step.
- Offering to convert a session from one `distance_unit` to the other.

---

## Domain model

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

A shoe can be chosen when `date_retired` is null, or when `date_retired` is on or after `session_date`. `date_first_used` does not exclude a shoe. Another user's shoe, or an id that is not a shoe, is invalid. A typed brand or model that is not a saved shoe id is invalid.

Saving shoes does not write `running_shoes.date_first_used`. The Gear page derives the shown date from the stored column and these rows.

### Editing a session that already has shoes

Session update rechecks the saved shoe rows.

If the new `session_date` is after a shoe's `date_retired`, the update fails unless the client confirms. The 422 pointer is `#/training_session/session_date`. The form shows a confirmation dialog that names each affected shoe and offers to set those `date_retired` values to the new session date. Confirm sends the same session update with `confirm_shoe_retirement_updates` true. That write is the only path that changes `date_retired` on an already retired shoe. Cancel leaves `date_retired` as it is and restores the date field to the session's current date. One dialog covers every affected shoe on the session.

If the session distance is cleared, or reduced below the sum of the shoe distances, the update fails. Pointer: `#/training_session/sport_details/distance`.

If `distance_unit` changes while any shoe row has a distance, the update fails. Pointer: `#/training_session/sport_details/distance_unit`. A unit change succeeds when every shoe row omits distance.

The app does not convert shoe mileage when the session unit changes. To repair a blocked distance or unit edit, keep the current session distance and unit, walk the edit flow to the shoes step, remove the shoe rows, save the session with the new distance or unit, then add the shoe rows again.

---

## API

Shoes are a nested resource on the training session. Session create, update, show, and index do not accept a shoes payload. Show and index include the association.

`POST/PUT /api/v1/training_sessions/:training_session_id/shoes`

Permit `shoes` as an array of `id`, `running_shoe_id`, `distance`, `distance_unit`, and `position`. Do not permit a session id or a user id on the row. An empty array is valid.

```json
{
  "shoes": [
    {
      "id": "<uuid>",
      "running_shoe_id": "<uuid>",
      "distance": "6.2",
      "distance_unit": "mi",
      "position": 1
    }
  ]
}
```

The client sends `position` from the field array, starting at 1. When `position` is omitted, use the array index plus 1.

### Create

`POST /api/v1/training_sessions/:training_session_id/shoes`

- Success → 201 and `{ "shoes": [ ... ] }`. An empty array is success and stores no rows.
- Session already has shoe rows → 409, `"Shoes already exist for this session"`. The client should PUT instead.

### Update

`PUT /api/v1/training_sessions/:training_session_id/shoes` replaces the full list:

- Rows with an existing `id` belonging to this session are updated.
- Rows with a new client UUID (or no id) are created.
- Existing rows whose ids are absent from the array are destroyed.
- Re-apply `position` from the payload (or array order).
- Success → 200 and `{ "shoes": [ ... ] }`.
- An empty array destroys every row on the session.

422 pointers:

- `#/shoes/0/running_shoe_id` when the shoe is missing, not the user's, already on this session, or retired before `session_date`.
- `#/shoes/0/distance` and `#/shoes/0/distance_unit` for the distance rules.
- `#/shoes` when the sum exceeds the session distance, or any row has a distance and the session does not.

Ownership is scoped through `current_user.training_sessions`. Another user's session, or an unknown id, is 404.

The response includes each row with the shoe's brand, model, nickname, and `date_retired` so the card and the session edit form can render without a second request. Order by `position`. Show and index use the same row shape.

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
    "nickname": "Volt",
    "date_retired": null
  }
]
```

The key is an empty array when the session has no shoe rows.

---

## Frontend

### Shoes step

Route: `/training-sessions/:id/shoes`. Title: Shoes.

The session step does not collect shoes. After the earlier steps succeed, every sport continues to this route:

- Indoor running or cross training: after the session step.
- Indoor strength: after exercises.
- Outdoor running or cross training: after weather.
- Outdoor strength: after exercises, then weather, then shoes.

The step opens with no rows on create, which is a valid session.

Each row is a shoe already in the closet. The autocomplete lists the user's shoes that were active on the session date: `date_retired` is null, or `date_retired` is on or after that date. The label is brand and model, plus the nickname when it is present. Free text does not submit. Add shoe appends a row, in the same way Add Exercise appends an exercise. Each row can be removed. The same shoe cannot be added twice.

When the session has a distance, the row has an optional distance field and shows the session's unit. The user does not pick a different unit. When the session has no distance, the row has no distance field.

An empty closet leaves the autocomplete empty. The step can still be saved with no rows. This form does not create a shoe.

Submit uses `POST` when the session has no shoe rows and `PUT` when it does. Create sends a client UUID for each new row. After save, the user returns to the training sessions list.

**Skip and continue** returns to the list without writing shoes. On edit, skip leaves the existing shoe rows as they are. **Back to edit training session** returns to the session step.

Edit loads the saved rows in `position` order, including a session that was saved with none. Users reach this step by walking the edit flow. A session that was created without shoes can gain rows here.

### Training session card

When the session has shoe rows, list them on the training session card. Each row uses the Lucide `SportShoe` icon, then brand and model, the nickname when present, and the row distance with its unit when present. A row with no distance omits the mileage. A session with no shoes adds nothing to the card. The sport badge is unchanged. `SportShoe` remains the running badge, and it is also the icon on these rows.

---

## Seeding

Shoe rows live in `backend/db/seeds/training_session_shoes.csv` (`id`, `training_session_id`, `running_shoe_id`, `distance`, `distance_unit`, `position`). Attach each row to the matching seeded session and shoe. Shoe-row UUIDs use `seed_id("training_session_shoe", row["id"])`. A session with no matching CSV rows has no shoes.

---

## Related specs

- [`spec/training_sessions/spec.md`](../training_sessions/spec.md) — parent session and multi-step log/edit flow. Shoes are a parent association, shared by every sport, and the last step.
- [`spec/running_shoes/spec.md`](../running_shoes/spec.md) — the closet. The shown first-used date, latest-used sort, retirement floor, and delete block read the shoe rows defined here.
- [`spec/training_session_weather/spec.md`](../training_session_weather/spec.md) — outdoor weather step, which continues to shoes.
