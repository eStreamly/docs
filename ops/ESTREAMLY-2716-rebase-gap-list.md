# ESTREAMLY-2716 rebase gap list (2026-07-31)

## Rebase status

| Repo | Branch | Base | Tip (local) |
| --- | --- | --- | --- |
| StreamifyWeb | `feature/DEVELOPMEN-2716-merchant-onboarding-ai` | `origin/master` | onboarding agent + setup-status + Daily fix |
| StreamifyCoreClient | `feature/DEVELOPMEN-2716-merchant-onboarding-ai` | `origin/master` | Getting Started hub + first-event wizard |

Web builds successfully after rebase conflict resolution.

## AC vs shipped (MVP)

| AC item | Status |
| --- | --- |
| `/admin/getting-started` checklist | Present in Core commit |
| Shopify public-app auto-approve | Verify in `HandlePostCreationTasksAsync` during QA (may still need tweak) |
| One-click import-all (50 + continue) | ProductController + product-sync UI present |
| First-event wizard | Present |
| Onboard-completed → hub | onboard-completed component updated |
| `ensure-daily-room` without RTMP | Fixed post-rebase (`EnsureDailyRoomAsync`) |
| Rule-based agent confirm-before-mutate | `OnboardingAgentService` (keyword) |
| Funnel instrumentation | `onboarding-funnel.service.ts` present — verify event names in QA |
| Bedrock | Deferred to ESTREAMLY-2790 |

## SQL

No new EF-mapped tables in the rebased MVP commit set. Manifest `sql: []` remains OK.

## Do not merge to staging

Until explicit QA handoff per ticket AC. Push rebased feature branches for review first.
