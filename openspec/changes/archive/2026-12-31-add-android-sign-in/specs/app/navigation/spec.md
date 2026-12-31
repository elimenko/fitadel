# Spec Delta

## MODIFIED Requirements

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
