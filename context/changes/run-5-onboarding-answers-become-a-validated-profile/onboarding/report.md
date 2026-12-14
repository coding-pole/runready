---
change_id: run-5-onboarding-answers-become-a-validated-profile
profile_sha256: "sha256:d7bb8c8fe002314c3530e54b2faab78085405ceaf43a12b01521ab4fde5fb0fb"
---
# Onboarding

Existing repository (an iOS and watchOS app with a local Swift package). The profile was already verified by the earlier onboarding (change foundation-baseline). It was converted to schema version 2 by the migration and its tracker section now points at Linear team RUN, so its hash changed and the record in `.cp/onboarding.json` no longer matched. No command was changed: every command was run again unchanged.

## Decisions
- full_check: `xcrun swift test --package-path Packages/RunReadyKit` (kept from the existing profile; passes).
- Adopted without asking: all existing commands, paths, protected paths and publication settings stay as they were; only the tracker section changed, in the setup conversation.

## Gaps
- none
