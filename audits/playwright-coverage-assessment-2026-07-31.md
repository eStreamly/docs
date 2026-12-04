# Playwright UI coverage assessment — 2026-07-31

**Suite location:** workspace `e2e/` (PR to Core: ESTREAMLY-2664)  
**Target:** `E2E_TARGET=qa` → https://www.estreamlyqa.com  
**Projects:** primarily `chrome-desktop` (+ mobile / edge / qa-admin)

## Smoke gate (chrome-desktop `@smoke`)

Result after overnight fixes: **39 passed, 2 skipped** (ops untagged).

Covers: login/signup/reset, legal pages, a11y smoke on public pages, player embeds/icons, admin route guards (anonymous + admin), store routes, Watch-removal redirect.

## Spec inventory vs product surfaces

| Product surface | Specs | Coverage depth | Gap |
| --- | --- | --- | --- |
| Auth / login | `auth.spec.ts`, setups | Good smoke | Dedicated USER viewer account falls back to Admin on QA |
| Route guards | `route-guards.spec.ts`, `ops-route-guards.spec.ts` | Good for admin/anonymous | Ops smoke deferred; viewer role not distinct |
| Marketing home | a11y + responsive | Thin | No CTA conversion paths |
| Merchant store | `store.spec.ts` | Smoke only | No product PDP / cart from storefront |
| Watch | `watch.spec.ts` | Updated for 2785 redirect | Legacy carousel asserts removed |
| Embedded player | `player-embeds`, `player-icons`, `player-products-panel`, `player-interactivity` | Moderate | Checkout back/PiP/swipe need deeper tags |
| Checkout / payments | `checkout.spec.ts` | Partial | Stripe/Magento need live fixtures |
| Admin analytics / dashboard | `admin-dashboard.spec.ts` | Moderate | Live Now product-row asserts need live event |
| Admin config / integrations | `admin-config.spec.ts` | Thin | Contact Sales mobile (2725) not asserted |
| Admin mobile layout | `admin-mobile-layout.spec.ts` | Dialog layout | Upcoming filters (2726) partial |
| Broadcaster / go-live | `broadcaster.spec.ts`, `broll.spec.ts` | Partial | Daily go-live needs camera permissions / room |
| Onboarding | `onboarding.spec.ts` | Thin | HubSpot calendar (2727) pending PR merge |
| Legal | `legal.spec.ts` | Good | — |
| A11y | `a11y.spec.ts` | Public pages | Admin/player axe gaps → 2789 |
| Visual regression | `visual-regression.spec.ts` | Snapshot baselines | Flaky on QA chrome without golden refresh |
| Crawl | `crawl.spec.ts` | Route discovery | Not a functional assert |
| Ops dashboard | `ops-*.spec.ts` | Present | Needs real OPS credentials |

## Rough coverage estimate

| Layer | Estimate |
| --- | --- |
| Critical routes smoke-covered | **~55–65%** of public + admin shells |
| Deep interaction (checkout, go-live, Live Now products) | **~25–35%** |
| Mobile-specific | **~30%** (admin dialog + responsive smoke) |
| Role matrix (USER vs ADMIN vs OPS vs Super Admin) | **~40%** (QA persona seeding incomplete) |

## Recommendations

1. Seed a true USER-only viewer + OPS account on QA; stop Admin fallback in `viewer.setup.ts`.
2. Merge Core e2e PR; wire `qa-smoke.yml` secrets.
3. Add tagged `@w1` specs for Live Now product rows and checkout back-arrow (2700/2703 acceptance).
4. Keep ops out of default `@smoke` until OPS JWT role is verified.
