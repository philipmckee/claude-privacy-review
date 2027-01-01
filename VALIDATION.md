# Validation record

Candidate 0.2.0-rc2. Native macOS validation is pending. The historical device counts in Method.md came from an earlier local check. They are not acceptance criteria for this version.

## Reproduce the checks

1. Unzip the candidate in a new directory. Review the scripts. In Terminal type `cd `, drag the extracted folder into Terminal and press Return.
2. Run `/bin/bash validate.sh`. The manifest checks all eight distributed scripts, tests and documents. Git metadata files .gitignore and .gitattributes are optional and excluded. It cannot authenticate the publisher. This checks syntax and creates temporary synthetic files in an isolated folder. It deletes only that temporary folder on exit. Expect seven PASS lines and “PASS offline validation”.
3. On an authorised Mac, run `/bin/bash validate.sh --local` for the same checks followed by a read-only scan of the current account’s standard Claude Desktop cache. No Python or administrator privileges are required. No network request is made by the scripts.
4. Keep output local. Record macOS version, architecture, whether validation passed and whether the scan completed. Never share raw files or identifiers. A different count from the original review is expected as the cache changes. An inaccessible or absent cache means coverage is inconclusive, even when synthetic tests pass.
5. The expanded test suite runs with `python3 test_check.py` where Python 3.8 or later is available. The suite uses temporary synthetic data only.

## Release status

| Check | Result |
|---|---|
| Linux synthetic tests | 20 passed |
| Linux offline validation | 7 passed |
| Native macOS offline validation | Pending |
| Native macOS read-only scan | Pending |

Before release, rerun checks from the extracted archive and update this record. Regenerate SHA256SUMS after editing any listed file. Use invented examples for any bug report.
