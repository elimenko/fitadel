# identity/language Specification

## Purpose

Lets people sign in, create an account and read Fitadel's emails in English or in Russian, in
the language that the app already speaks with them.

## Requirements

### Requirement: English and Russian

The sign-in pages and the emails SHALL be available in English and in Russian: everything that
people see and what a screen reader says.

#### Scenario: Signing in in Russian

- **GIVEN** the app is in Russian
- **WHEN** a person goes through the pages for signing in, for a new account and for a
  forgotten password
- **THEN** every word is Russian, except for names such as Fitadel and Google

#### Scenario: A mistake on the page

- **GIVEN** the sign-in page is in Russian
- **WHEN** they send a wrong password
- **THEN** the page comes back in Russian, and so does its message

#### Scenario: How long to wait

- **GIVEN** too many attempts to sign in on a page in Russian
- **WHEN** the page asks them to wait
- **THEN** the number and its word fit together: "через 1 минуту", "через 2 минуты", "через 5
  минут"

#### Scenario: An app that Fitadel doesn't know

- **GIVEN** an app with an unknown name asks for a sign-in in Russian
- **WHEN** the error page opens
- **THEN** it is in Russian, and only the technical line below is English

### Requirement: The language of the app

The pages SHALL be in the language of the app that opened them, from the first page to the way
back. When that language is unknown, or the pages don't speak it, they SHALL be in the first of
the browser's languages that they speak, and in English when they speak none of them.

#### Scenario: Another language than the phone's

- **GIVEN** the phone is in English, and the person chose Russian in the app
- **WHEN** they press «Войти»
- **THEN** the pages are in Russian

#### Scenario: An app that doesn't say its language

- **GIVEN** an app that doesn't say its language, and a browser whose languages are Polish and
  then Russian
- **WHEN** the sign-in page opens
- **THEN** it is in Russian

#### Scenario: A browser in another language

- **GIVEN** an app that doesn't say its language, and a browser that knows only Polish
- **WHEN** the sign-in page opens
- **THEN** it is in English

#### Scenario: The time to sign in is over

- **GIVEN** a page that has been open for so long that Fitadel has forgotten the sign-in, in a
  browser in Russian
- **WHEN** they send it
- **THEN** the page that asks them to start again is in Russian

### Requirement: Emails in the language of the page

An email SHALL be in the language of the page on which it was asked for. The pages behind its
link SHALL be in the language of the email, on every device.

#### Scenario: Creating an account

- **GIVEN** a person creates an account on a page in Russian
- **WHEN** they open the link of the email on a computer in English
- **THEN** the email was in Russian, its subject too, and so are the page behind the link and
  the one that follows

#### Scenario: A forgotten password

- **GIVEN** the app is in English on a phone in Russian, and they ask there for a new password
- **WHEN** they choose one through the link of the email
- **THEN** the email, the page behind its link and the email about the changed password are in
  English

#### Scenario: An address that has an account already

- **GIVEN** a page in Russian
- **WHEN** somebody creates an account there with an address that has one already
- **THEN** the page is the same as for a new address, and the email that goes to the address is
  in Russian

### Requirement: Every word on the screen

The pages SHALL show all of their text within the width of a small phone, also with letters
twice as large.

#### Scenario: Large letters

- **GIVEN** a small phone with letters twice as large, and pages in Russian
- **WHEN** they open any of the pages
- **THEN** no word is cut off, and nobody has to move the page sideways to read
