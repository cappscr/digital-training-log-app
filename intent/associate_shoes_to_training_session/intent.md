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
- As a user I want to be able to add shoes I used before I started using DTL to track my training sessions and I know the date I first used the shoes.
- I want DTL to keep track of the _actual_ date first used if I associate a pair of shoes to a training session before my entered date first used (or don't enter a date first used when I create the shoes). Additionally, if I change or remove _that_ particular association I want the app to show me the new updated date first used.
- I want DTL to keep track of the _latest_ date I used a pair of shoes. When I view the shoes in the closet the active shoes should be sorted with the most recently used shoes on the top of the list. 

## Proposed outcome

Users can add segments to their training sessions that detail which shoe or shoes that they wore. Associating a pair of shoes with a training session that took place before the shoe's date first used should update the serialized value of date first used.

## In scope

- A new table and model that joins running shoes to training sessions with an optional mileage field.
- Columns include a `distance` and `distance_unit` with the same validations as the training session versions of those fields
- The association is with the `TrainingSession` model as any of the delegated types can be associated to shoes
- Mileage on individual rows is optional
- The total of the mileage entered for the shoes used must be less than or equal to the total distance of the training session and an uncovered remainder is allowed
- If the training session has no distance then all shoe rows must omit distance, a training session with no distance but contains shoe rows with distances would be invalid
- The `distance_unit` for the training session and the shoe mileage rows must be the same, mixed units fails validation
- Session create/update do not accept shoe rows as shoes are written on a separate step with a dedicated endpoint.
- A new serialized value of `date_of_first_training_session` will be the date of the earliest associated training session for a given pair of shoes (calculated at request time).
- A new serialized value of `date_of_latest_training_session` will be the date of the latest associated training session for a given pair of shoes (calculated at request time).
- The edit form will display and modify the `date_first_used` column; however, a field description will be shown to the user if there exists an associated training session (`date_of_first_training_session` is not `null`) with a date earlier than the current value of the field or if the field is `null` (`date_of_first_training_session`). If the user changes the field to a date earlier than the earliest associated training session the description clears.
  - Something along these lines: `"Earliest logged session: Feb 1, 2026. The gear list shows the earlier of this field and that date."`
- The running shoe card will utilize the earlier value of `date_first_used` or `date_of_first_training_session`
- The active shoe sort will utilize the `date_of_latest_training_session` with latest dates on top.
- The `"Not used yet"` on the running shoe card is only displayed when `date_first_used` and `date_of_first_training_session` are both null
- A session can still be saved with zero shoe rows
- Session and shoe must belong to the same user
- Shoes will need to be queried by `date_retired` is `null` _or_ `date_retired` is on or after the training session's date
- A shoe can no longer be retired on a date that is earlier than the `date_of_latest_training_session`. The retire dialog should only offer dates on or after the most recent associated training session.
- A shoe can no longer be deleted if it is associated with a training session.
- Shoe rows (Brand, model, nickname, and mileage) are shown on the Training Session card with the `SportShoe` icon
- For now, a shoe only appears once per session
- Deleting a training session deletes its join rows, which _could_ enable the deleting of the shoe again if it was the only associated training session

## UX

The shoe fields should appear in their own form and own route, which should render for all sport types as the final step at the end of the create/edit training session workflow.

- Indoor running or cross training sessions – after the session create/edit step
- Indoor strength training sessions – after the exercises step
- Outdoor running or cross training sessions – after the weather step
- Outdoor strength training sessions, exercises, then weather, and then shoes

Indoor session save, indoor strength exercises save, weather save, and skip and continue on weather all return to the training session list today; however, these targets all need to be updated to the continue to the shoe step. The shoe save and skip and continue buttons will now continue to the list. Like weather, the shoe form should offer the same "Skip and continue" button since creating shoe rows is optional. The underlying training session is still valid without shoe rows. On edit "Skip and continue" leaves existing shoe rows as they are.

With shoes associated to the training session this will place new constraints on the user's ability to freely edit training session data. Where possible a reasonable attempt to automatically clean up will be made; however, the following scenarios will be blocked until the shoe issue is remedied:
- A session date moves after a shoe's `date_retired`. This case should be automatically solved by presenting the user with a confirmation dialog that offers to update the `date_retired` to the session's new date. Cancel would leave `date_retired` as is and flip form state back to the sessions current date.
- Session distance is cleared or reduced below the shoe mileage total, or the `distance_unit` is switched from one value to the other. These should cause the update to fail with appropriate error messages. To remedy the user should remove shoe rows, convert the `distance_unit` of the session and then remake the shoe rows. 

The shoe fields present an autocomplete listing the user's shoes that were active (non-retired) on the date of the training session; however, unlike existing autocompletes in the app the selected value must already be a pair of shoes. The form should fail validation if the user enters a pair of shoes that hasn't been saved yet. Similar to exercises and sets in the strength training fields there should be a button that allows users to add additional shoes to a training session. The form should also default to "No shoes", which means zero rows and is a valid condition. Additionally, users should be able to add or edit the shoes associated to an existing training session that was created without shoes. Eventually a menu will be added to the training session card that will navigate users directly to the shoe step; however, that is out of scope here. Instead users will edit shoes by walking through the edit training session flow to the final step where shoes will be editable. 

## Out of scope

- Converting mileages between units
- Calculating or displaying the total mileage on a pair of shoes
- Being able to create a new pair of shoes from the shoe form
- Creating complex workouts where each workout step can carry its own shoe association
- Creating a menu on the `TrainingSessionCard` that will navigate users directly to various steps in the create/edit training session flow
- Offering to convert a session from one `distance_unit` to the other. In the future this could be an additional confirmation dialog that would flip a training session or its shoe rows when one of the select fields is toggled in the create/edit training session flow