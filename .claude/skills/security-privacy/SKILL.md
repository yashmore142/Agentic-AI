---
name: security-privacy
description: Security and privacy rules — auth tokens, secrets, logging, permissions, network security, exported components, deep links, backups, and Play/App Store privacy declarations. Use when touching login/auth, tokens, API keys, logging, permissions, manifest/Info.plist, network config, or user data.
---

# Security & privacy

Token storage design for this project: `docs/SECURE_STORAGE.md` (read the relevant section before changing auth).

## Hard rules
- Tokens only via `TokenStorage` / `SecureStore` (Android Keystore; iOS Keychain in KMP). Never in plain DataStore,
  SharedPreferences, database, files, `BuildConfig`, `UiState`, nav args, analytics, or crash reports.
- Secrets/API keys: `local.properties` / CI secrets / `.xcconfig` (git-ignored) → build config. Never in source or
  `strings.xml`. Claude must not read or edit secret files (enforced by hooks).
- Logging: Timber/Kermit only, debug builds only; HTTP logging redacts `Authorization`; never log PII, tokens, or full
  request bodies with personal data.
- Network: HTTPS only (`network_security_config.xml` with cleartext disabled; iOS ATS on). Consider certificate pinning
  only with a rotation plan.

## Android manifest checklist
- `android:exported="false"` unless needed; exported components validate every intent extra.
- Deep links: `autoVerify="true"`, validate and sanitize parameters; never trust them for auth decisions.
- Backup: exclude the secure token store (`data_extraction_rules.xml`, `backup_rules.xml`).
- Permissions: request only what's used, at the moment it's needed, with rationale UI; handle "don't ask again".
- `FLAG_SECURE` on screens showing sensitive data (payments, OTP), if required by the product.
- WebView: JavaScript off unless needed; no `addJavascriptInterface` for untrusted content.

## iOS (KMP) checklist
Keychain accessibility `AfterFirstUnlockThisDeviceOnly`, wipe on fresh install; every permission has an
`NS…UsageDescription`; `PrivacyInfo.xcprivacy` declares required-reason APIs.

## Data handling
- Validate input at boundaries (forms, deep links, API responses — don't crash on unexpected nulls).
- Clear tokens, caches, and user DB tables on logout.
- Biometrics for sensitive actions: `BiometricPrompt` with a Keystore key requiring user authentication (separate
  from the token key).

## Store declarations (release)
Google Play **Data safety** form and iOS **App Privacy** must match what the app and its SDKs actually collect —
list SDKs and data types when preparing a release.

## Review red flags (Blocker)
Hard-coded keys · tokens outside `TokenStorage` · `usesCleartextTraffic="true"` · logging tokens/PII · exported
component without validation · disabled TLS checks (`TrustManager` accepting all).
