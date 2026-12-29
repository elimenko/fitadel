# Security checklist

The security questions every change answers before code is written: the design's
**Security** section goes through these areas and, for each, says how the change meets
it or why it doesn't apply. The change-reviewer subagent checks the code against those
answers.

The areas follow the chapters of the [OWASP Application Security Verification Standard
(ASVS) 5.0](https://owasp.org/www-project-application-security-verification-standard/),
narrowed to what Fitadel has today. A diary is personal health data, so the bar is
ASVS Level 1, plus Level 2 wherever a change touches a user's data. Add an area here
when the system gains something new (file uploads, a web app, payments).

## Access control (ASVS V8)

- Every route needs an access token: the services' global `AccessTokenGuard` refuses
  requests without one. A public route is marked `@Public()` and listed in the
  gateway's public routes, and the design says why it is public.
- Data is read and changed only for its owner: queries are scoped by the `Viewer` from
  the token, never by a user id the client sends. A test shows that another user's data
  is neither returned nor changed.

## Authentication and tokens (ASVS V6, V9, V10)

- Services accept only tokens from Fitadel's issuer and verify them themselves, even
  behind the gateway ([authentication](../architecture/authentication.md)).
- A new kind of token, client or sign-in flow gets an ADR.

## Input validation (ASVS V2)

- Every input is validated at the boundary with a zod schema: body, query, path and
  headers. Numbers have ranges, strings have lengths, lists have a maximum size.
- Business rules (ownership, limits, states) are enforced in the service, not trusted
  from the client.

## Injection (ASVS V1)

- SQL goes through Prisma or a `$queryRaw` tagged template, whose values are bound
  parameters. Never `$queryRawUnsafe` or SQL built from strings.

## API behavior (ASVS V4)

- Errors are RFC 9457 problem details with the right status code
  (`libs/services/http`). Every response, including errors, is in the OpenAPI document.
- The work one request can cause is bounded: list sizes, batch sizes, page sizes.

## Errors and logging (ASVS V16)

- Responses never carry stack traces, SQL or internal identifiers beyond the resource's.
- Logs never contain tokens, secrets or a user's diary data; a user id is enough.
- Personal data stays out of URLs: query strings end up in logs.

## Data protection (ASVS V14)

- A change stores only the personal data it needs, and says in the design what it adds.
- Deleting data really deletes it, unless the design says why it is kept.

## Configuration and secrets (ASVS V13)

- Secrets come from the environment and are never committed; a new variable is added to
  the `.env.example` next to it.
- A new dependency with install scripts is approved in `pnpm-workspace.yaml`.

## Communication between services (ASVS V12)

- In production only the gateway reaches the services' ports. A new connection between
  services carries the caller's token, or a service identity the design describes.

## Cryptography (ASVS V11)

- No hand-written cryptography: use the platform's or a maintained library's.
