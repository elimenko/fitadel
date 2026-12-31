# app/appearance Specification

## Purpose

Decides how Fitadel looks to a person: the theme and the background they choose, the sky
that follows their day, and the logo they recognise it by on the phone and in the browser.

## Requirements

### Requirement: Choosing the theme

The app SHALL let people choose between the theme of their phone, dark and light. Until they
choose, it SHALL follow the phone. A choice SHALL apply to every page at once.

#### Scenario: Following the phone

- **GIVEN** nobody has chosen a theme, and the phone is light
- **WHEN** the phone changes to dark
- **THEN** the app becomes dark too

#### Scenario: Choosing a theme

- **GIVEN** the phone is light
- **WHEN** they choose the dark theme in Settings
- **THEN** every page is dark at once
- **AND** the app stays dark whatever the phone does

### Requirement: Choosing the background

The app SHALL let people choose between a sky and a plain background, in both themes. Until
they choose, it SHALL be the sky. A choice SHALL apply to every page at once.

#### Scenario: Plain background

- **WHEN** they choose the plain background in Settings
- **THEN** every page has a single colour behind it instead of a sky

### Requirement: The sky follows the day

The sky SHALL be the one of the current part of the day, by the phone's clock: morning from
5:00, midday from 11:00, evening from 17:00 and night from 22:00.

#### Scenario: A new part of the day begins

- **GIVEN** the app is open at 16:59 and shows the midday sky
- **WHEN** it becomes 17:00
- **THEN** the app shows the evening sky

#### Scenario: Coming back later

- **GIVEN** they left the app in the morning without closing it
- **WHEN** they come back to it at 23:00
- **THEN** the app shows the night sky

### Requirement: Choices are kept

The app SHALL keep the chosen theme and background on the device and use them from the first
page of the next start. A stored choice that it can't read SHALL count as not chosen.

#### Scenario: The next start

- **GIVEN** they chose the light theme and the plain background, and the phone is dark
- **WHEN** they start the app again
- **THEN** its first page is light and plain

#### Scenario: A choice the app doesn't know

- **GIVEN** the device holds a theme that this version of the app doesn't have
- **WHEN** the app starts
- **THEN** it follows the phone, and the other choices are kept

### Requirement: Readable status bar

The phone's clock and symbols at the top of the screen SHALL stay readable while a page
scrolls below them.

#### Scenario: Scrolling a long page

- **GIVEN** a page that is longer than the screen
- **WHEN** they scroll it, so that large numbers pass below the clock
- **THEN** the clock can still be read

### Requirement: One logo everywhere

Fitadel SHALL show the same logo wherever it shows one. That includes the app's icon, the
start screen, the browser's tab and the sign-in pages.

#### Scenario: The icon among other apps

- **WHEN** the app is installed on a phone
- **THEN** its icon shows the logo, complete in whatever shape the phone cuts icons to

#### Scenario: Icons in the colours of the wallpaper

- **GIVEN** a phone with Android 13 or later that shows icons in the colours of its wallpaper
- **WHEN** they look at the home screen
- **THEN** Fitadel's icon has these colours too

#### Scenario: Starting the app

- **WHEN** they start the app
- **THEN** the phone shows the logo, on a dark or a light background like the phone's theme,
  until the first page appears

#### Scenario: A sign-in page in a browser

- **WHEN** a sign-in page is open in a browser
- **THEN** its tab shows the logo
