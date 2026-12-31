# app/language Specification

## Purpose

Lets people use the app in English or in Russian, in the language their phone already
speaks or in the one they choose themselves.

## Requirements

### Requirement: English and Russian

Everything the app says SHALL be available in English and in Russian: what people see and
what a screen reader says.

#### Scenario: The app in Russian

- **GIVEN** the language of the app is Russian
- **WHEN** they go through all of its pages
- **THEN** every word is Russian, except for names such as Fitadel and the word "English" in
  the choice of languages

### Requirement: Choosing the language

The app SHALL let people choose between the language of their phone, English and Russian.
Until they choose, it SHALL use the first of the phone's languages that it speaks, and
English when it speaks none of them. A choice SHALL apply to every page at once.

#### Scenario: A phone in Russian

- **GIVEN** nobody has chosen a language, and the phone is in Russian
- **WHEN** the app opens
- **THEN** it is in Russian

#### Scenario: A phone with several languages

- **GIVEN** nobody has chosen a language, and the phone's languages are Polish and then
  Russian
- **WHEN** the app opens
- **THEN** it is in Russian

#### Scenario: A phone in another language

- **GIVEN** nobody has chosen a language, and the phone knows only Polish
- **WHEN** the app opens
- **THEN** it is in English

#### Scenario: Choosing a language

- **GIVEN** the app is in Russian, like the phone
- **WHEN** they choose English in Settings
- **THEN** every page is in English at once

#### Scenario: Finding one's own language

- **GIVEN** the app is in a language they can't read
- **WHEN** they look at the choice of languages in Settings
- **THEN** each language is called by its own name: "English" and "Русский"

### Requirement: The language is kept

The app SHALL keep the chosen language on the device and use it from the first page of the
next start.

#### Scenario: The next start in the chosen language

- **GIVEN** they chose English on a phone in Russian
- **WHEN** they start the app again
- **THEN** its first page is in English
