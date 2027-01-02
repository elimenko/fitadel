# Roadmap

Fitadel is built in phases. Phases 0–8 make up the MVP.
UI/UX is designed mobile-first on every platform.

## MVP

### Phase 0: Foundations

- [x] Nx workspace, repository conventions
- [x] Architecture decision records
- [x] CI with `nx affected`
- [x] Local infrastructure with Docker Compose

### Phase 1: Food catalog

- [x] Food catalog service with search
- [x] Import from Open Food Facts
- [x] Barcode lookup (catalog first, then Open Food Facts live)
- [x] Custom and manually entered foods (users until Phase 2: development headers)
- [x] Observability baseline: OpenTelemetry instrumentation, local metrics/logs/traces stack

### Phase 2: Identity

- [x] OpenID Connect provider (authorization code + PKCE)
- [x] User accounts and sign-in
- [x] Email verification and password reset
- [x] API gateway (Envoy): routing, token validation at the edge, rate limiting
- [x] Sign-in with Google (federated identity)

### Phase 3: Goals and diary

- [x] Goals with a deficit or surplus in % or kcal → daily calorie budget
- [x] Food diary with daily totals
- [x] Event-driven integration between services (Kafka)
- [x] Distributed tracing across services and Kafka; dashboards and alert rules

### Phase 4: Spec-driven development

- [x] Spec-driven development with OpenSpec: every change starts as a proposal with
      specs, a design and tasks, and the specs stay current as the system changes
- [x] Agent guardrails: hooks, review and verification agents, security checklists

### Phase 5: App for Android and web

- [x] Wireframes and visual direction for the first screens
- [x] Design system: tokens, components and a component catalog; the sign-in pages use
      the same tokens
- [ ] Flutter app, one codebase for Android and web: sign-in, diary, adding food, goals
- [ ] Burned calories: every day starts with your usual number, which you can change by
      hand for that day; the calorie goal is a deficit or surplus against them, in % or
      kcal, and replaces the one against fixed maintenance calories
- [ ] Barcode scanning with the camera
- [ ] Web version signed in through a backend-for-frontend (BFF)
- [x] English and Russian localization
- [x] Appearance settings: dark or light theme, sky gradient or a plain background
- [x] App icon, start screen and browser tab icon, all made from one drawing of the logo:
      a new logo changes one file

### Phase 6: Infrastructure as code

- [ ] AWS account with guardrails: single sign-on, budgets
- [ ] Terraform: remote state, modules, plans on pull requests
- [ ] Deployments from GitHub Actions to AWS through OpenID Connect, with no stored keys
- [ ] Cloud environment: network, PostgreSQL, Kafka, the services and the web app
- [ ] A domain of our own, for the web app, the sign-in pages and the way back into the
      Android app
- [ ] Continuous delivery on merge; running cost and teardown documented
- [ ] Monitoring and alerting for the cloud environment: the Phase 3 SLO alerts, with
      real notifications
- [ ] Backups with a tested restore
- [ ] Portable by design: open standards and a thin AWS-specific layer, so the stack
      can move to another cloud if AWS costs too much to run

### Phase 7: AI assistant

- [ ] Model access: users bring their own Anthropic or OpenAI key, or use the app's key
      within per-user limits
- [ ] Generic foods from USDA FoodData Central, with translated names
- [ ] The assistant proposes diary entries; the user confirms them.
      The app stays the system of record.
- [ ] Assistant screen in the app: describe a meal, then review and confirm the
      proposed entries
- [ ] Evaluations: meal descriptions with the expected entries, to measure accuracy

### Phase 8: Android release

- [ ] Play Store test track
- [ ] A round through the whole app with TalkBack, Android's screen reader
- [ ] A round on an older Android as well: Fitadel runs on Android 8 and later
- [ ] Verified sign-in links (App Links), which need the public domain from Phase 6

## After the MVP

### Phase 9: AI software factory

- [ ] "Report a problem" in the web and Android apps
- [ ] Reports become GitHub issues; a triage agent classifies them
- [ ] An agent implements approved issues and opens a pull request
- [ ] A person approves the merge; continuous delivery deploys it
- [ ] Notifications and approvals through a Telegram bot

### Phase 10: AI development tools

- [ ] Superpowers skills on top of the OpenSpec workflow
- [ ] Codebase knowledge graph (Graphify), measured against plain search
- [ ] AI pipelines in Dagu, compared with GitHub Actions

### Phase 11: Wearables and engagement

- [ ] Activity sync via Android Health Connect (Garmin, Oura): burned calories fill in by
      themselves and can still be changed by hand
- [ ] Push notifications and progress charts

### Phase 12: Kubernetes and production hardening

- [ ] Kubernetes on AWS (EKS)
- [ ] Security hardening, cost controls

## Phase numbers

The phases were renumbered on 2026-11-30, 2026-12-03 and 2026-12-25. On 2026-12-27 the
Android app moved into Phase 5; Phase 8 kept its release. Documents written before
2026-11-30, such as ADRs 0009, 0010 and 0013, use the old numbers:

| Old                                 | New                                                   |
| ----------------------------------- | ----------------------------------------------------- |
| 4: Web, with infrastructure as code | 5: App for Android and web, 6: Infrastructure as code |
| 5: Android                          | 5: App for Android and web, 8: Android release        |
| 6: AI assistant                     | 7: AI assistant                                       |
| 7: Wearables and engagement         | 11: Wearables and engagement                          |
| 8: Production                       | 12: Kubernetes and production hardening               |
