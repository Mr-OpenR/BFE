# Contributing

1. Set up the toolchain as in [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).
2. Make the change, with a test for any new logic or feature.
3. Run `blood check bfe.main`, `blood test` and the test groups that cover what you touched.
4. Update `docs/COMPATIBILITY.md` when a feature is added or its limits change. Mark a feature
   Complete only when a test covers it.

Rules for code:

- Use the Windows API when Windows already does the job.
- Declare every Windows function in `src/os.blood` and describe new COM interfaces in
  `docs/WINDOWS_INTEGRATION.md`.
- Report every filesystem error to the user or in the task's result list.
- Tests may only touch files in folders they create themselves.
- Add no telemetry and no network access.

By contributing you agree that your work is released under the MIT License.
