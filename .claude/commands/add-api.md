---
description: Add a REST endpoint end-to-end (DTO, Retrofit API, mapper, repository method, error mapping, tests)
model: sonnet
argument-hint: "<feature-name> <METHOD /path> [request/response JSON sample or description]"
---

Add API integration: **$ARGUMENTS**

1. If a JSON sample was given, derive DTOs from it exactly (`@Serializable`, `@SerialName` for snake_case,
   nullable for optional fields, sensible defaults). If not, ask me for the contract or mark fields `TBD`.
2. Add the function to `<Feature>Api` (create the interface if needed) with correct annotations
   (`@GET/@POST`, `@Path`, `@Query`, `@Body`), `suspend`, returning the DTO (or `Response<Dto>` if headers/status matter).
3. Mapper `Dto.toDomain()` in `data/mapper/`. Domain model must not expose DTO types.
4. Repository: add the method to the domain interface and implementation; wrap with `safeApiCall`,
   map HTTP codes → `DataError.Network` (401 UNAUTHORIZED, 408/timeout REQUEST_TIMEOUT, 429 TOO_MANY_REQUESTS,
   5xx SERVER, no connectivity NO_INTERNET, parse failure SERIALIZATION). If offline-first, write to Room and expose the DAO Flow.
5. Tests: mapper test, repository test using MockWebServer or a fake API (success, each error class).
6. Update the spec's Data section. Verify with module tests + `assembleDebug`.
