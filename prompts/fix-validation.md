# Fix validation prompt

Review a proposed security fix without applying changes.

1. State the security invariant the fix is intended to restore.
2. Compare before/after behavior and identify bypasses.
3. Check compatibility and potential regressions.
4. Propose unit/integration tests that run only in a local or isolated test environment.
5. Confirm whether the original finding is resolved, partially resolved, or unresolved.
6. Do not claim success without test evidence.
