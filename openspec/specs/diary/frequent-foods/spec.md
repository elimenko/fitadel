# diary/frequent-foods Specification

## Purpose

Puts a user's staples one step away: the foods they logged on the most days lately,
each with the reason it is listed, ready to copy into a day. The rule is simple and
stated in every answer, so a user can tell why a food is in the list or isn't.

## Requirements

### Requirement: Frequent foods list

The diary SHALL return the signed-in user's frequent foods for a window: for each
distinct food listed, its entry, the number of days it was logged on in the window and
its latest date in the window. The response SHALL state the window's length in days and
the minimum number of days a food needs to be listed. Only the user's own entries SHALL
be considered.

#### Scenario: A food logged on several days

- **GIVEN** the user logged oatmeal on December 1, 3 and 5, with 50 g on December 5
- **WHEN** they request their frequent foods for December 25
- **THEN** oatmeal is listed with 3 days, last logged on December 5, and its entry is
  the 50 g entry of December 5
- **AND** the response states a window of 90 days and a minimum of 2 days

#### Scenario: Another user's diary

- **GIVEN** another user logged a food on many days, which the signed-in user logged on
  2 days
- **WHEN** the signed-in user requests their frequent foods
- **THEN** that food is listed with 2 days and the signed-in user's own entry

#### Scenario: Empty diary

- **GIVEN** the user has no diary entries
- **WHEN** they request their frequent foods
- **THEN** the list is empty, and the window and minimum are still stated

### Requirement: An item's entry

An item's entry SHALL be the food's entry with the latest date in the window, and of
those the one logged last, in the same representation as any diary entry.

#### Scenario: Two entries on the latest day

- **GIVEN** the user logged 50 g of oatmeal on December 4, then 30 g and later 80 g on
  December 5
- **WHEN** they request their frequent foods for December 25
- **THEN** oatmeal's entry is the 80 g entry of December 5

### Requirement: Distinct foods

Entries for a catalog food SHALL count as the same food when they have the same food
id, whatever name the food had when each was logged. Manual entries SHALL count as the
same food when their names are exactly equal, case included. Manual entries without a
name SHALL NOT be counted or listed. Two different catalog foods, or a catalog food and
a manual entry, SHALL count as different foods even when their names are equal.

#### Scenario: A catalog food renamed between entries

- **GIVEN** the user logged a catalog food on two days, and the catalog renamed it in
  between
- **WHEN** they request their frequent foods
- **THEN** the food is listed once, with 2 days

#### Scenario: Manual entries with the same name

- **GIVEN** the user logged a manual entry "Homemade soup" on two days
- **WHEN** they request their frequent foods
- **THEN** "Homemade soup" is listed once, with 2 days

#### Scenario: Names that differ only in case

- **GIVEN** the user logged "Homemade soup" on one day and "homemade soup" on another
- **WHEN** they request their frequent foods
- **THEN** neither is listed, since each was logged on 1 day

#### Scenario: Manual entries without a name

- **GIVEN** the user logged manual entries with calories only, on many days
- **WHEN** they request their frequent foods
- **THEN** none of them is listed

### Requirement: Days are counted, not entries

A food's count SHALL be the number of distinct diary dates it was logged on in the
window: more entries of it on one date, in the same or different meals, SHALL count that
date once. The date SHALL be the diary date the entry belongs to, not when it was
logged.

#### Scenario: Several entries on one day

- **GIVEN** the user logged almonds three times on December 10 and once on December 11
- **WHEN** they request their frequent foods
- **THEN** almonds are listed with 2 days

#### Scenario: One day, two meals

- **GIVEN** the user logged oatmeal at breakfast and at lunch on December 10, and at
  breakfast on December 11
- **WHEN** they request their frequent foods with no meal
- **THEN** oatmeal is listed with 2 days

#### Scenario: An entry logged later for an earlier day

- **GIVEN** today the user logged a banana for December 1, and one for December 2
- **WHEN** they request their frequent foods for December 25
- **THEN** the banana is listed with 2 days, last logged on December 2

### Requirement: Counting window

The request SHALL name the date the window ends on, as a calendar date. The window SHALL
be the 90 days ending on that date, both ends included. Entries dated before the window
or after its end SHALL NOT be counted, and SHALL NOT be an item's entry. A request
without a date, or with one that is not a valid calendar date, SHALL be refused as a bad
request.

#### Scenario: Entries at the edges of the window

- **GIVEN** the user logged a food on September 27 and December 25, and another on
  September 26 and December 25
- **WHEN** they request their frequent foods for December 25
- **THEN** the first food is listed with 2 days, and the second isn't listed

#### Scenario: Entries after the window's end

- **GIVEN** the user logged a food on December 24, and planned it for December 26 and 27
- **WHEN** they request their frequent foods for December 25
- **THEN** the food isn't listed, since it was logged on 1 day in the window

#### Scenario: Missing or invalid date

- **WHEN** the user requests their frequent foods without a date, or with "2026-02-30"
- **THEN** the request is refused as a bad request

### Requirement: Minimum days

A food SHALL be listed only when it was logged on at least 2 days in the window.

#### Scenario: A food logged on one day

- **GIVEN** the user logged a food once, and another on two days
- **WHEN** they request their frequent foods
- **THEN** only the second food is listed

### Requirement: Order

Foods SHALL be ordered by the number of days, most first. Foods with the same number of
days SHALL be ordered by their latest date, latest first, then by when their entry was
logged, last first.

#### Scenario: More days first

- **GIVEN** the user logged oatmeal on 5 days and a banana on 3, the banana more recently
- **WHEN** they request their frequent foods
- **THEN** oatmeal comes before the banana

#### Scenario: Equal days

- **GIVEN** the user logged oatmeal and a banana on 3 days each, the banana's latest
  date being later
- **WHEN** they request their frequent foods
- **THEN** the banana comes before oatmeal

### Requirement: Filter by meal

The request MAY name a meal. Then only entries in that meal SHALL be counted, and an
item's entry SHALL be its latest entry in that meal. A meal that is not breakfast, lunch,
dinner or snack SHALL be refused as a bad request.

#### Scenario: A food eaten at several meals

- **GIVEN** the user logged oatmeal at breakfast on 3 days and at lunch on 2 other days
- **WHEN** they request their frequent foods for breakfast
- **THEN** oatmeal is listed with 3 days and its latest breakfast entry
- **AND** without a meal, it is listed with 5 days

#### Scenario: Unknown meal

- **WHEN** the user requests their frequent foods for "brunch"
- **THEN** the request is refused as a bad request that names the allowed meals

### Requirement: Limit

The list SHALL hold at most 20 foods unless the request names a limit. A limit SHALL be a
whole number from 1 to 50; any other value SHALL be refused as a bad request.

#### Scenario: Default limit

- **GIVEN** the user logged 25 different foods, each on 2 days or more
- **WHEN** they request their frequent foods without a limit
- **THEN** the 20 first in order are listed

#### Scenario: Limit outside 1 to 50

- **WHEN** the user requests their frequent foods with a limit of 0, 51 or "two"
- **THEN** the request is refused as a bad request

### Requirement: Logging a frequent food again

An item's entry SHALL be loggable again by copying it into a day, with the existing copy
of entries; the new entry has the amount and values of the copied one.

#### Scenario: Copying an item's entry

- **GIVEN** oatmeal is listed with its 50 g entry
- **WHEN** the user copies that entry to December 26
- **THEN** December 26 has a 50 g oatmeal entry with the same values

### Requirement: Signed-in users only

The frequent foods SHALL be available only to a signed-in user, for their own diary.

#### Scenario: No access token

- **WHEN** a request for frequent foods has no access token
- **THEN** it is refused as unauthorized
