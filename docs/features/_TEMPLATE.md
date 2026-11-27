# Feature: <Feature Name>

- **Status:** Draft | Approved | In progress | Done
- **Module:** `:feature:<name>`
- **Owner:** <name>
- **Last updated:** YYYY-MM-DD

## 1. Goal
One or two sentences: what user problem this solves.

## 2. User stories & acceptance criteria
- [ ] As a <user>, I can <action> so that <benefit>.
  - Given … when … then …
- [ ] …

## 3. Screens & navigation
| Screen | Route (type-safe) | Args | Entry from | Exits to |
|--------|-------------------|------|------------|----------|
| `<Name>Screen` | `@Serializable object <Name>Route` | — | Home | Detail |

UI states per screen: Loading · Content · Empty · Error (· Offline).

## 4. Domain
- Models: `…`
- Repository interface: `…Repository` — functions & return types
- Use cases: `…UseCase` — inputs, outputs, validation rules

## 5. Data
- API endpoints: `GET /…` → `…Dto` (fields)
- Local storage: database table `…Entity` (Room or SQLDelight, per ARCHITECTURE.md) / DataStore keys
- Caching / offline strategy:
- Error mapping:

## 6. Presentation
- `UiState` fields:
- `UiAction`s:
- `UiEffect`s:

## 7. Non-functional
- Accessibility:
- Analytics events:
- Performance (large lists, images, pagination):
- Security / privacy:

## 8. Test plan
- Unit: …
- UI: …
- Manual QA checklist: …

## 9. Open questions
- …

## 10. Implementation checklist (Claude updates this as it works)
- [ ] Domain
- [ ] Data
- [ ] Presentation
- [ ] DI
- [ ] Navigation wired in `app`
- [ ] Tests green
- [ ] Previews (light/dark)
- [ ] Docs updated
