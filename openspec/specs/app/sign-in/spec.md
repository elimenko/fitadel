# app/sign-in Specification

## Purpose

Makes sure that people see only their own diary: who may see the app's pages, how a person
signs in and out, and how long they stay signed in.

## Requirements

### Requirement: Only for people who are signed in

The app SHALL show its pages only to a person who is signed in. Everyone else SHALL see the
welcome page, which says what Fitadel is for and lets them sign in.

#### Scenario: The first start

- **WHEN** a person opens the app for the first time
- **THEN** they see the welcome page with a button to sign in
- **AND** it tells them that they can create an account on the next page

#### Scenario: The web version

- **WHEN** a person opens the web version of the app
- **THEN** its welcome page says that signing in there comes later, and has no button

### Requirement: Signing in

People SHALL sign in on Fitadel's own pages in the phone's browser, in every way these pages
offer. The app SHALL NOT ask for a password or see one. Afterwards it SHALL show the Diary.

#### Scenario: Signing in with a password

- **GIVEN** a person with an account
- **WHEN** they press the button to sign in, and enter their email and password on the page
- **THEN** the browser closes and they see the Diary

#### Scenario: Creating an account

- **GIVEN** a person without an account
- **WHEN** they press the button to sign in, create an account on these pages, confirm their
  email and sign in
- **THEN** the browser closes and they see the Diary

#### Scenario: A forgotten password

- **GIVEN** a person who has forgotten their password
- **WHEN** they press the button to sign in, choose a new password through the link in the
  email, and sign in with it
- **THEN** the browser closes and they see the Diary

#### Scenario: While they sign in

- **WHEN** a person has pressed the button to sign in
- **THEN** the welcome page says that they are signing in, and the button can't be pressed
  again

### Requirement: Every sign-in asks

Fitadel SHALL ask a person to sign in each time a sign-in starts in the app's name, even when
the browser still knows them.

#### Scenario: Signing in again

- **GIVEN** a person who signed in to the app and signed out again a minute later
- **WHEN** they press the button to sign in
- **THEN** they have to sign in on the page again

#### Scenario: Another app in Fitadel's name

- **GIVEN** a person who has signed in with this browser before
- **WHEN** another app on the phone starts a sign-in in Fitadel's name
- **THEN** it gets nothing unless the person signs in on the page it opened

### Requirement: Leaving the sign-in

Closing the browser or cancelling on its pages SHALL lead back to the welcome page, without
an error message.

#### Scenario: Cancelling

- **GIVEN** the sign-in page is open
- **WHEN** they press "Cancel" there, or close the browser
- **THEN** they see the welcome page as before, and can start again

### Requirement: A sign-in that doesn't work

When a sign-in fails, the app SHALL say so on the welcome page and let people try again. It
SHALL tell a missing connection apart from every other reason.

#### Scenario: No connection

- **GIVEN** the phone can't reach Fitadel
- **WHEN** they try to sign in
- **THEN** the welcome page says that Fitadel can't be reached and to check the connection

#### Scenario: An answer to a sign-in nobody started

- **GIVEN** a person is signing in
- **WHEN** the app gets an answer that doesn't belong to this sign-in
- **THEN** the app refuses it, and the welcome page says that the sign-in didn't work

### Requirement: Staying signed in

A person SHALL stay signed in until they sign out, haven't used the app for 90 days, or
signed in a year ago. This SHALL NOT need a connection.

#### Scenario: Coming back the next day

- **GIVEN** a person who signed in yesterday
- **WHEN** they open the app
- **THEN** they see the Diary without signing in

#### Scenario: Opening the app without a connection

- **GIVEN** a person who is signed in, and a phone without a connection
- **WHEN** they open the app
- **THEN** they see the Diary

#### Scenario: After a long break

- **GIVEN** a person who last used the app 91 days ago
- **WHEN** they open it with a connection
- **THEN** they see the welcome page, which says that they have been signed out

### Requirement: A sign-in that ended elsewhere

When a sign-in has ended on the server, the app SHALL show the welcome page as soon as it
learns of it, and SHALL say that the person has been signed out.

#### Scenario: A new password

- **GIVEN** a person who is signed in, and has set a new password in a browser since
- **WHEN** they open the app with a connection
- **THEN** they see the welcome page, which says that they have been signed out

### Requirement: A new password

A new password SHALL end every sign-in from before it, also one that isn't finished yet.

#### Scenario: A sign-in with the old password

- **GIVEN** someone who has entered the old password, but isn't in the app yet
- **WHEN** the person sets a new password
- **THEN** this sign-in asks for a password again, and the old one no longer works

### Requirement: Whose account it is

Settings SHALL show the email address of the account the person is signed in with.

#### Scenario: Looking at the account

- **GIVEN** a person signed in as anna@example.com
- **WHEN** they open Settings
- **THEN** they see anna@example.com

### Requirement: Signing out

Settings SHALL let people sign out, and SHALL ask before it happens. Signing out SHALL remove
the sign-in from the phone, and SHALL end it on the server when there is a connection.

#### Scenario: Signing out in Settings

- **WHEN** they choose to sign out and confirm it
- **THEN** they see the welcome page
- **AND** what the phone had stored no longer gives access to the account

#### Scenario: Changing their mind

- **WHEN** they choose to sign out and then cancel
- **THEN** they are still signed in and see Settings

#### Scenario: Signing out without a connection

- **GIVEN** a phone without a connection
- **WHEN** they choose to sign out and confirm it
- **THEN** they see the welcome page, and the phone holds nothing of the sign-in any more

### Requirement: The sign-in stays on the phone

The app SHALL keep the sign-in encrypted on the phone. It SHALL NOT let it be backed up or
copied to another phone. A sign-in that it can't read SHALL count as signed out.

#### Scenario: A new phone

- **GIVEN** a person who set up a new phone with the data of their old one
- **WHEN** they open the app there
- **THEN** they see the welcome page
