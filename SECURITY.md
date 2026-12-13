# Security

## Reporting a vulnerability

Please report it privately through GitHub's
[private vulnerability reporting](https://github.com/cbyrd01/loveseattv-tvos/security/advisories/new)
(the repository's **Security** tab ▸ **Report a vulnerability**). Don't open a public issue.

LoveseatTV is maintained by one person in their own time: expect an answer within a week. Only
the latest commit on `main` is supported.

## Keys and tokens

LoveseatTV is bring-your-own-key. No API key, token or credential is ever committed, bundled
or shipped: TMDB, Schedules Direct and Home Assistant credentials are supplied by whoever runs
it. If you find one in this repository or its history, report it as above.

## How the app is built

- No third-party Swift packages without the maintainer's approval (CLAUDE.md); the app uses
  Apple's frameworks.
- It talks only to the LoveseatTV server and Home Assistant you configure, and treats what they
  send as untrusted. Credentials live in the Keychain, never in the app bundle or logs.
