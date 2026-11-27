---
description: Write or complete tests for a class, file, or feature and make them pass
model: sonnet
argument-hint: "<class/file/feature path>"
---

Write tests for: **$ARGUMENTS**

For one class/file, do this directly. For a whole feature or module, delegate to the `android-test-engineer` subagent with this brief:
- Target: $ARGUMENTS
- Follow `docs/TESTING.md` (fakes over mocks, `MainDispatcherRule`, Turbine for flows, Truth assertions,
  descriptive backtick names).
- Cover: happy path, every error branch, edge cases (empty, null, boundaries), cancellation where relevant.
- For composables: Compose UI tests on the stateless Screen asserting content and that `onAction` fires.
- Run the module's tests and iterate until green. Do not change production code unless a real bug is
  found — if so, report the bug and the fix separately.

Then report: tests added, pass/fail counts, any bugs found, and untested areas remaining.
