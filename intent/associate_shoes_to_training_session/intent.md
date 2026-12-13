---
title: associate running shoes to training session
author: Chris Capps
status: in-progress
issue: 616
---

# Intent: associate running shoes to training session

## Problem

A user can add running shoes to the app now; however, they cannot yet associate those shoes to their training sessions. Additionally, most apps in this space, allow you to associate one activity to one pair of shoes; however, a logical training session could involve segments of wearing different shoes or even no shoes at all.

## Use Cases

- As a user I want to be able to add shoes _before_ I actually use them in a training session.
- As a user I want to be able to add shoes I used before I started usind DTL to track my training sessions and I know the date I first used the shoes.
- I want DTL to keep track of the _actual_ date first used if I associate a pair of shoes to a training session before my entered date first used (or don't enter a date first used when I create the shoes). Additionally, if I change or remove _that_ particular association I want the app to show me the new updated date first used.

## Proposed outcome

Users can add segments to their training sessions that detail which shoe or shoes that they wore. Associating a pair of shoes with a training session that took place before the shoe's date first used should update the serialized value of date first used.

## In scope

- A new table and model that joins running shoes to training sessions with an optional mileage field.
- Columns include a `distance` and `distance_unit` with the same validations as the training session versions of those fields
- The association is with the `TrainingSession` model as any of the delegated types can be associated to shoes
- Milage on a individual rows is optional
- The total of the mileage entered for the shoes used must be less than or equal to the total distance of the training session and an uncovered remainder is allowed
- If the training session has no distance then all shoe rows must omit distance, a training session with no distance but contains shoe rows with distances would be invalid
- The `distance_unit` for the training session and the shoe mileage rows must be the same, mixed units fails validation
- A new serialized value of `date_of_first_training_session` will the date of the earliest associated training session for a given pair of shoes (calculated at request time).
- The edit form will display and modify the `date_first_used` column; however, a field description will be shown to the user if there exists an associated training session (`date_of_first_training_session` is not `null`) with a date earlier than the current value of the field or if the field is `null` (`date_of_first_training_session`). If the user changes the field to a date earlier than the earliest associated training session the description clears.
  - Something along these lines: `"Earliest logged session: Feb 1, 2026. The gear list shows the earlier of this field and that date."`
- The running shoe card and active shoe sort will all utilize the earlier value of `date_first_used` or `date_of_first_training_session`
- The `"Not used yet"` on the running shoe card is only displayed when `date_first_used` and `date_of_first_training_session` are both null
- A session can still be saved with zero shoe rows
- Session and shoe must belong to the same user
- Shoes will need to be queried by `date_retired` is `null` _or_ `date_retired` is on or after the training session's date
- A shoe can no longer be retired on a date that is earlier than the newest associated training session. The retire dialog should only offer dates older than the most recent associated triaining session.
- A shoe can no longer be deleted if it is associated with a training session.
- Shoe rows (Brand, model, nickname, and mileage) are shown on the Training Session card with the `SportShoe` icon
- For now, a shoe only appears once per session
- Deleting a training session deletes its join rows, which _could_ enable the deleting of the shoe again if it was the only associated training session

## UX

The shoe fields should render for all sport types but are going to go into a seperate form step at the end. The shoe fields present an autocomplete listing the user's shoes that were active (non-retired) on the date of the training session; however, unlike existing autocompletes in the app the selected value must already be a pair of shoes. The form should fail validation if the user enters a pair of shoes that hasn't been saved yet. Similar to exercises and sets in the strength training fields there should be a button that allows users to add additional shoes to a training session. The form should also default to "No shoes", which means zero rows and is a valid condition. Additionally, users should be able to add or edit the shoes associated to an existing training session that was created without shoes.

## Out of scope

- Converting mileages between units
- Calculating or displaying the total mileage on a pair of shoes
- Being able to create a new pair of shoes from the training session form
- Splitting up the training session form beyond making shoe association a separate step
- Creating complex workouts where each workout step can carry its own shoe association