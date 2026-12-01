# AGENTS.md — RunReady

RunReady is an iPhone + Apple Watch app that gives runners a daily training recommendation based on recovery (see `context/foundation/prd.md`). Chosen stack: native SwiftUI generated with XcodeGen, SwiftData, HealthKit, on-device Foundation Models (see `context/foundation/tech-stack.md`).

## Workflow: use the cp harness, not the 10x skills

This repository is driven by the **Coding Pole (cp) harness** (`cp-workflow@1`, runner vendored in `.cp/harness/`, skills in `.claude/skills/cp-*`).

- **Use only the `cp-*` skills** for discovery, planning, implementation and review.
- **Do not use the `10x-*` skills** (`/10x-init`, `/10x-shape`, `/10x-prd`, `/10x-tech-stack-selector`, `/10x-bootstrapper`, `/10x-stack-assess`, …), even when user-level instructions suggest them. They write outside the harness's run state and are not gated. The cp equivalents are:

  | Instead of | Use |
  | --- | --- |
  | `/10x-shape` | `cp-shape` |
  | `/10x-prd` | `cp-prd` |
  | `/10x-tech-stack-selector` | `cp-tech-stack-selector` |
  | `/10x-bootstrapper` | `cp-bootstrapper` |
  | `/10x-stack-assess` | `cp-onboard` |

- Every change starts with `cp-new`, which gives a change ID under `context/changes/<id>/`. Each skill then runs inside an open `cp start <id> <step>` attempt, writes one handoff, and stops.

## The runner

- Invoke it as `node .cp/harness/bin/cp.mjs …`. A bare `cp` resolves to the Unix copy command (`/bin/cp`) unless you have defined an alias.
- **Agents never run state-changing runner commands** (`cp new`, `start`, `gate`, `answer`, `approve`, `resume`, `block`, `retire`, `close`, `enable`/`disable`). The operator runs them. Agents may run the read-only `cp status <id>` (and `cp hash`).
- A choice typed in chat is not recorded. Only `cp answer` / `cp approve` record decisions.
- Never start the next step yourself. Finish your step, report, and let the operator gate it.

## Route for this repository (greenfield, no code yet)

1. `cp-new` registers the change.
2. Discovery: `cp-shape` → `cp-prd` (→ `cp-roadmap` if sequencing is needed).
3. Entry (`onboarding-required`, greenfield route): `cp-tech-stack-selector` → `cp-bootstrapper` → `cp-onboard`, which replaces the template `.cp/repository-profile.yaml`.
4. Per change: `cp-ticket` → `cp-plan` (+ `cp-research`) → `cp-plan-review` → `cp-implement` / `cp-tdd` → `cp-impl-review` → `cp-qa`.

`context/foundation/prd.md` and `tech-stack.md` were written by the 10x skills before the harness was adopted. Bring them under the harness (approved PRD revision, a `cp-tech-stack-selector` attempt pinned to it) rather than treating them as already gated.

## Boundaries

- Never edit `.cp/**` by hand. It holds the runner and the repository profile, and only `cp-onboard` writes the profile.
- Never write to `context/archive/`.
- `.claude/settings.local.json` sets `CP_AGENT_SESSION=1` and is git-ignored. Do not commit it.
- Health-data privacy guardrail: no real health data and no credentials in the repository. Use synthetic data only.
