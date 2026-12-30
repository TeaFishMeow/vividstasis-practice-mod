# Contributing

Thanks for helping improve the mod.

## Before opening a pull request

- Reproduce the issue on the supported game build.
- Keep original game assets and user saves out of commits.
- Run `python -m compileall -q PracticeMod release`.
- For packaging changes, follow the [Windows build and fixture tests](docs/technical-notes.md).
- Run the existing QA matrix when the gameplay code changes.
- Explain how the change preserves normal-mode scoring and save behavior.

## Pull request notes

Include the test result, the game version, and any known visual or audio limitations. Changes to the patch format must update the manifest validation and the release documentation.
