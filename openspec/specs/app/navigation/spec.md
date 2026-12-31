# app/navigation Specification

## Purpose

Lets people move around the app: between its main pages, to adding food and back again,
the same way from every page.

## Requirements

### Requirement: Main pages

The app SHALL have three main pages: Diary, Goals and Settings. From each of them the other
two SHALL be one tap away, and it SHALL be clear which one is open. For a person who is
signed in, the app SHALL open with the Diary.

#### Scenario: Opening the app

- **GIVEN** a person who is signed in
- **WHEN** they open the app
- **THEN** they see the Diary, marked as the open page
- **AND** they can go to Goals and to Settings

#### Scenario: Going to another main page

- **GIVEN** the Diary is open
- **WHEN** they tap Goals
- **THEN** they see Goals, marked as the open page

### Requirement: Main pages keep their place

While the app is open, a main page SHALL be as the person left it when they come back to it.

#### Scenario: Coming back to a page

- **GIVEN** they scrolled down in Settings and then opened the Diary
- **WHEN** they open Settings again
- **THEN** Settings is still scrolled to the same place

### Requirement: Adding food from every main page

Every main page SHALL offer to add food. Closing Add food SHALL lead back to the page it
was opened from.

#### Scenario: Opening and closing Add food

- **GIVEN** Goals is open
- **WHEN** they open Add food and close it
- **THEN** they see Goals again

### Requirement: Going back

The phone's back button or gesture SHALL go back one step at a time: from Add food to the
page below it, from Goals or Settings to the Diary, and from the Diary out of the app.

#### Scenario: Back from Add food

- **GIVEN** they opened Add food from Goals
- **WHEN** they go back
- **THEN** they see Goals

#### Scenario: Back from another main page

- **GIVEN** Goals is open
- **WHEN** they go back
- **THEN** they see the Diary

#### Scenario: Back from the Diary

- **GIVEN** the Diary is open
- **WHEN** they go back
- **THEN** they leave the app
