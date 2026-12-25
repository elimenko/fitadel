# diary/recent-foods Specification

## Purpose

Lets a user log again what they logged before without searching or scanning: the foods
from their own diary, distinct and most recent first, each ready to copy into a day.

## Requirements

### Requirement: Recent foods list

The diary SHALL return the signed-in user's recent foods: for each distinct food in
their diary, its latest entry, in the same representation as any diary entry. Items
SHALL be ordered by when their entry was logged, newest first. Only the user's own
entries SHALL be considered.

#### Scenario: Foods logged on several days

- **GIVEN** the user logged oatmeal on Monday, a banana on Tuesday and oatmeal again on
  Wednesday
- **WHEN** they request their recent foods
- **THEN** the list is oatmeal (Wednesday's entry), then the banana

#### Scenario: Another user's diary

- **GIVEN** another user logged a food the signed-in user never logged
- **WHEN** the signed-in user requests their recent foods
- **THEN** that food is not in the list

#### Scenario: Empty diary

- **GIVEN** the user has no diary entries
- **WHEN** they request their recent foods
- **THEN** the list is empty

### Requirement: Distinct foods

Entries for a catalog food SHALL count as the same food when they have the same food
id. Manual entries SHALL count as the same food when their names are exactly equal.
Manual entries without a name SHALL NOT appear in the list.

#### Scenario: Same catalog food with different amounts

- **GIVEN** the user logged 50 g of oatmeal, then 80 g of the same oatmeal
- **WHEN** they request their recent foods
- **THEN** oatmeal appears once, with the 80 g entry

#### Scenario: Manual entries with the same name

- **GIVEN** the user logged a manual entry "Homemade soup" twice, with different calories
- **WHEN** they request their recent foods
- **THEN** "Homemade soup" appears once, with the later entry's calories

#### Scenario: Names that differ only in case

- **GIVEN** the user logged manual entries "Homemade soup" and "homemade soup"
- **WHEN** they request their recent foods
- **THEN** both appear, as two items

#### Scenario: Manual entry without a name

- **GIVEN** the user logged a manual entry with calories only
- **WHEN** they request their recent foods
- **THEN** that entry is not in the list

### Requirement: Recency is when an entry was logged

An entry's recency SHALL be the time it was logged, not the diary day it belongs to.
Changing an existing entry SHALL NOT change its recency. When the latest entry of a food
is deleted, the food's next latest entry SHALL take its place; when none is left, the
food SHALL leave the list.

#### Scenario: Logging for an earlier day

- **GIVEN** the user logged a banana for today, then logged yogurt for yesterday
- **WHEN** they request their recent foods
- **THEN** yogurt comes before the banana

#### Scenario: Latest entry deleted

- **GIVEN** the user logged oatmeal on Monday and on Tuesday
- **WHEN** they delete Tuesday's entry and request their recent foods
- **THEN** oatmeal is listed with Monday's entry

#### Scenario: Last entry deleted

- **GIVEN** the user logged a banana once
- **WHEN** they delete that entry and request their recent foods
- **THEN** the banana is not in the list

### Requirement: Filter by meal

When a meal is given, the list SHALL consider only the user's entries in that meal: each
item is the food's latest entry in that meal, even if the food was logged later in
another meal. An unknown meal SHALL be rejected as an invalid request.

#### Scenario: Food logged in two meals

- **GIVEN** the user logged eggs at breakfast on Monday and at dinner on Tuesday
- **WHEN** they request their recent foods for breakfast
- **THEN** eggs are listed with Monday's breakfast entry

#### Scenario: Food never logged in that meal

- **GIVEN** the user logged a banana only as a snack
- **WHEN** they request their recent foods for breakfast
- **THEN** the banana is not in the list

#### Scenario: Unknown meal

- **WHEN** the user requests their recent foods for the meal "brunch"
- **THEN** the request is rejected as invalid, naming the allowed meals

### Requirement: Limit

The list SHALL hold at most 20 items by default. The diary SHALL accept a limit from 1 to
50; any other limit SHALL be rejected as an invalid request. There SHALL be no time window: an
entry of any age can appear.

#### Scenario: More foods than the limit

- **GIVEN** the user logged 25 distinct foods
- **WHEN** they request their recent foods without a limit
- **THEN** the list holds the 20 most recent

#### Scenario: Limit out of range

- **WHEN** the user requests their recent foods with a limit of 51
- **THEN** the request is rejected as invalid

#### Scenario: Old entries

- **GIVEN** the user's only entry was logged two years ago
- **WHEN** they request their recent foods
- **THEN** that entry is listed

### Requirement: Logging a recent food again

Each item SHALL carry the id of the entry it shows, so that copying that entry logs the
food again with the same amount and values, through the existing copy of entries.

#### Scenario: Copy an item to today

- **GIVEN** the user's recent foods list oatmeal with its 80 g entry from Monday
- **WHEN** they copy that entry to today's breakfast
- **THEN** today's breakfast has a new 80 g oatmeal entry with Monday's values
- **AND** oatmeal moves to the top of their recent foods

### Requirement: Signed-in users only

The recent foods list SHALL require a valid access token. A request without one SHALL be
rejected as unauthenticated.

#### Scenario: No access token

- **WHEN** a request for recent foods has no access token
- **THEN** it is rejected as unauthenticated
