---
title: associate running shoes to training session
author: Chris Capps
status: in-progress
issue: 616
---

# Intent: associate running shoes to training session

## Problem

A user can add running shoes to the app now; however, they cannot yet associate those shoes to their training sessions. Additionally, most apps in this space, allow you to associate one activity to one pair of shoes; however, a logical training session could involve segments of wearing different shoes or even no shoes at all.

## Proposed outcome

Users can add segments to their training sessions that detail which shoe or shoes that they wore. Associating a pair of shoes with a training session that took place before the shoe's date first used should update the date first used.

## In scope

- A new table and model that joins running shoes to training sessions with an optional mileage field.
- Columns include a `distance` and `distance_unit` with the same validations as the training session versions of those fields
- The association is with the `TrainingSession` model as any of the delegated types can be associated to shoes
- The training session form gains the ability for a user to add zero or more pairs of shoes to a cross training or running training session
- Milage on a individual rows is optional
- The total of the mileage entered for the shoes used must be less than or equal to the total distance of the training session and an uncovered remainder is allowed
- If the training session has no distance then all shoe rows must omit distance, a training session with no distance but contains shoe rows with distances would be invalid
- The `distance_unit` for the training session and the shoe mileage rows must be the same, mixed units fails validation
- Updating the shoe's `date_first_used` if associated with a training session that is older than the column's current value this only moves the value to an earlier date never a later or null date
- Updating the shoe's `date_first_used` if the current `date_first_used` is `null`
- Updating the date on a training session would only update the `date_first_used` on the shoe if the new date is earlier than the current value; however
- A session can still be saved with zero shoe rows
- Session and shoe must belong to the same user
- Shoes will need to be queried by active as of the date of the session

## UX

The shoe fields should render for all sport types. The shoe fields present an autocomplete listing the user's active (non-retired) shoes; however, unlike existing autocompletes in the app the selected value must already be a pair of shoes. The form should fail validation if the user enters a pair of shoes that hasn't been saved yet. Similar to exercises and sets in the strength training fields there should be a button that allows users to add additional shoes to a training session. The form should also default to "No shoes", which means zero rows and is a valid condition.

## Out of scope

- Converting mileages between units
- Calculating or displaying the total mileage on a pair of shoes
- Being able to create a new pair of shoes from the training session form