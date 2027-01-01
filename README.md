# Claude privacy review

Philip McKee · Independent field guide · 1 January 2027 · Release 0.2.0

A narrow, local check for a known Sift request pattern in Claude Desktop on macOS, with an iPhone checklist and a [supplier exercise](Supplier-review.md). Independent of Anthropic and Sift. Start with [the vendor notice](https://support.claude.com/en/articles/19350237-chat-titles-and-location-data-erroneously-shared-with-our-fraud-prevention-provider).

## What can this answer?

Does the local cache still contain a URL resembling the one [David Bellamy documented](https://github.com/DavidBellamy/claude-sift-beacon-evidence)? A match is a lead. It cannot establish who read the data, the full contents of a transaction or what a recipient retained. A clean result cannot rule out past activity.

## Validate the download first

Run `/bin/bash validate.sh` from the extracted folder for the offline tests. Add `--local` to run the read-only cache scan after those tests pass. See the [validation record](VALIDATION.md) for reproducible steps and the current macOS test status. The checker uses only local files and prints categories and counts. Keep the output private.

## On your Mac

1. Only inspect your own local account or an environment you are authorised to review. Where evidence preservation matters, ask your incident response team before opening apps or running tools.
2. Extract the ZIP. Inspect check.sh and check.pl in a text editor. In Terminal type `cd ` with a space, drag the extracted folder into Terminal and press Return. Run the command below. No administrator access, dependencies to download or network connection are needed. The launcher expects Bash and Perl at the system paths shown in the scripts.
3. Keep the results local. Never upload cache files, full URLs, session identifiers or screenshots to an issue tracker or an AI service.

```sh
/bin/bash check.sh
```

The check reads the first 256 KiB of each regular 16-hex-digit file ending in `_0` under `~/Library/Application Support/Claude/Cache/Cache_Data`. It searches for HTTPS image URLs under s-cdn.anthropic.com/images/ ending in .gif followed by a query string. It skips symbolic links to files and rejects directory links below your home folder with one exception. If Cache points exactly to the relative name Cache.noindex, the checker opens that sibling directory directly. It rejects a second link at Cache.noindex or Cache_Data. It does not scan browsers, other accounts, backups or live traffic. Run only on a trusted local filesystem. Changing cache contents, alternate formats and encodings can affect counts. Multiple matches may refer to a single event.

| Output | How to interpret it |
|---|---|
| Generic | The title matches a short list of ordinary labels. A match does not establish that other fields were harmless. |
| Unclassified | The label is outside that list. A translated or newly introduced heading can produce this result. |
| Route or ID keys | A field contains a recognised page reference or an identifier key has a value. A reference can be a previous page. Identity is not verified. |
| HTTP 200 / Sift Science | Strings in the same file. The tool does not verify a certificate or bind a response to a request. |
| Skips, no eligible files or inaccessible cache | Incomplete. Do not grant extra privileges just to obtain a result. |

Exit 0 means the scan ran without skips, whatever the match count. Exit 2 indicates incomplete coverage or a missing prerequisite. Other nonzero codes indicate an error. On the web refresh open tabs and restart Desktop as advised in the notice.

## On an iPhone

Record the current version from Claude’s in-app information menu. Anthropic recommends 1.260709 or later for this issue. Check Settings → Privacy & Security → Location Services → Claude. Record the permission and whether Precise Location is enabled. Choose Never if location is unnecessary. There is no need to grant permission for this exercise.

[Apple’s App Privacy Report](https://support.apple.com/en-ie/102188) starts collecting when enabled and covers up to seven days. Review location accesses and domains separately. A domain contact cannot establish which information was transferred. The Mac hostname is not a mobile detection rule.

## Reproducibility

The original Mac review used Perl at the command line. This edition removes the private title preview and dates, recognises the generic heading “New session - Claude” and adds a Bash launcher. The original exercise involved two Macs. This release adds integrity checks, synthetic validation and stricter handling of page references. The packaged scripts were tested with synthetic records on Linux. On an Apple silicon Mac, all seven offline tests passed and the read-only scan completed without skips. The validator displays 0.2.0-rc2 because the tested scripts are unchanged. With Python 3.8+ available, run `python3 test_check.py` for offline tests using a temporary fake home folder. Python is optional.

[Case notes and related work](Method.md) · [Supplier review worksheet](Supplier-review.md)

Please report bugs using invented examples only. This snapshot carries no promise of ongoing detection coverage. Copyright 2027 Philip McKee. No third-party cache files or code are bundled.
