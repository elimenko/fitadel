# Spec Delta

## Purpose

Lets people check the password that they type on the sign-in pages, without giving it away to
others or leaving it behind in the browser.

## ADDED Requirements

### Requirement: Showing the password

Wherever the sign-in pages ask for a password, people SHALL be able to show what they have typed
and to hide it again. Every page SHALL open with the password hidden.

#### Scenario: Looking for a typing mistake

- **GIVEN** a person has typed a password and sees only dots
- **WHEN** they press "Show password"
- **THEN** they can read the password, and go on typing where they were

#### Scenario: Hiding it again

- **GIVEN** the password is shown
- **WHEN** they press the button once more
- **THEN** they see only dots

#### Scenario: Choosing a password

- **GIVEN** a person creates an account, or has opened the link for a new password
- **WHEN** they type the password
- **THEN** they can show and hide it in the same way

#### Scenario: A page that comes back

- **GIVEN** a person had shown their password and sent it, and it was wrong
- **WHEN** the page comes back with its message
- **THEN** the field is empty, and what they type into it is hidden

#### Scenario: With a screen reader

- **GIVEN** a person who uses a screen reader
- **WHEN** they reach the button, and when they press it
- **THEN** they hear "Show password" in the language of the page, and whether it is on

#### Scenario: A browser without JavaScript

- **GIVEN** a browser that runs no JavaScript
- **WHEN** the sign-in page opens
- **THEN** there is no such button, and signing in works as before

### Requirement: Only what was typed

The pages SHALL only show a password that the person typed or pasted there. A password that the
browser or a password manager filled in SHALL stay hidden until the field has been emptied.

#### Scenario: A saved password

- **GIVEN** the browser has filled in a saved password
- **WHEN** somebody who holds the device looks for the button, also after changing one letter
- **THEN** it isn't there, and the saved password can't be read

#### Scenario: Typing it after all

- **GIVEN** the browser has filled in an old password
- **WHEN** the person empties the field and types the new one
- **THEN** the button is there, and shows what they have typed

### Requirement: No trace of a shown password

Showing a password SHALL NOT make the browser save, send or learn more of it than typing it hidden
does. Pictures that a device takes of its own screen are the exception: a page can't prevent them.

#### Scenario: Sending it

- **GIVEN** the password is shown
- **WHEN** they press "Sign in"
- **THEN** it is hidden before it is sent, and the browser offers to save it as a password, as it
  does for a hidden one

#### Scenario: Leaving the page

- **GIVEN** the password is shown
- **WHEN** they go to another page and come back
- **THEN** it is hidden

#### Scenario: A browser that reopens its pages

- **GIVEN** the password is shown
- **WHEN** the browser saves its open pages to the disk, to reopen them after a restart
- **THEN** the password isn't among what it saves

#### Scenario: A keyboard that means well

- **GIVEN** the password is shown
- **WHEN** they type on
- **THEN** nothing adds a capital letter, corrects a word, checks the spelling or suggests how to
  go on
