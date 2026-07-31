# Merchant onboarding audit (ESTREAMLY-2571)

**Date:** 2026-07-31  
**Epic:** [ESTREAMLY-2569](https://streamifyshop.atlassian.net/browse/ESTREAMLY-2569)  
**Release:** 2.2.0

## Purpose

Map the end-to-end path from signup to a merchant that is reachable, can schedule live, and can go live — and list gaps between “onboarding complete” in the app and infra readiness.

## Swimlanes

### 1. App UI

| Path | Role |
| --- | --- |
| `StreamifyCoreClient/.../account/onboard/onboard.component.*` | Multi-step form (company → payment/products → terms); Shopify public-app collapses to one-shot |
| `.../onboard-completed/` | Thank-you after submit (pre-2716); 2716 redirects to Getting Started hub |
| Super-admin approve | `POST /api/Business/approve-business` sets `IsApproved = Y` |

Shopify private-app copy still implies ops contact / ~24h finalize. Public-app (`ecom=shopifypublicapp`) forces OMS shopify and completes in one submit.

### 2. API / BusinessService

File: `StreamifyWeb/Streamify.Service/Implementations/Business/BusinessService.cs`

| Method | Behavior |
| --- | --- |
| `CreateBusinessAsync` | Shortname = `Regex.Replace(BusinessName, "[^a-zA-Z0-9_.]+", "")` if empty; copies `DomainUrl` |
| `HandlePostCreationTasksAsync` | When `IsCompleted`: auto-approve only affiliate/marketing with payment disabled; always inserts `ChannelInfo` with `ChannelId = Shortname`; **skips user↔channel for Shopify** |
| `CompleteOnboardingAsync` | Social handles, UI config, IVS channel — does **not** set `IsApproved` |
| `CompleteOnboardingWithDataAsync` / `UpsertOnboardingAsync` | Livestream infra (IVS + Daily), optional DomainUrl, Shopify shop row, configs, **sets `IsApproved = Y`** when completing; Shopify user↔channel on upsert complete |
| `EnsureDailyRoomExistsAsync` (master) | Requires existing `RtmpServerConfig` or throws |
| 2716 worktree Daily ensure | Creates Daily room even without RTMP (keep for self-serve) |

### 3. Database

| Field / row | Notes |
| --- | --- |
| `Business.Shortname` | Tenant key; hostname first label for portal |
| `Business.DomainUrl` | Custom live/videos URL when ready |
| `Business.IsApproved` | Gates several Shopify product-sync paths when `N` |
| `Business.IsCompleted` | Form finished |
| `ChannelInfo` | ChannelId = Shortname |
| IVS / `RtmpServerConfig` | Streaming endpoints |
| Daily room | Named by Shortname / roomName |
| `BusinessShopifyShop` | Store URL + credentials; `AllowProductSync` |

### 4. EKS ingress

| Env | Path | Pattern |
| --- | --- | --- |
| Prod | `estreamly-aws-eks/src/namespace/estreamly-app/ingress/` | Shortname hosts in `1-nginx-ingress.yml` → `portal`; custom domains as `N-nginx-{merchant}-ingress.yml` with `upstream-vhost` |
| QA | `.../estreamly-app-dev/ingress/` | Same on `*.estreamlyqa.com` |

**Rule:** Always add `{shortname}.estreamly.com` (or QA) **even when** a custom-domain ingress exists. Banditos prod had custom domain only — shortname host missing (gap).

### 5. DNS / certs

- eStreamly-hosted: wildcard / platform certs for `*.estreamly.com` / `*.estreamlyqa.com` (ops-managed).
- Custom domain: merchant CNAME → `{shortname}.estreamly.com` (or agreed target); TLS via existing ingress/cert flow.

### 6. RTMPS (optional)

Under `estreamly-aws-eks/src/rtmps/`: per-merchant `stream/{shortname}/` deployment+service, plus kustomize configmaps and ArgoCD app-of-apps. Only when merchant restreams to YouTube/Facebook/etc.

### 7. Shopify product sync

- Admin API page size 250 with pagination for full jobs.
- Getting Started import-all (2716): first batch limit 50, then continue.
- Sync often gated on `IsApproved == Y`.

## Gap table

| State | App complete | Reachable at tenant URL | Can schedule live | Can go live |
| --- | --- | --- | --- | --- |
| Form submitted, `IsApproved=N` | Yes | No (no ingress / not approved) | Limited / blocked | No |
| Approved + IVS/Daily, no ingress | Yes | No | Often yes in admin | Broadcaster may work; public URL fails |
| Ingress shortname only | Yes | Yes (`*.estreamly.com`) | Yes | Yes (platform domain) |
| Custom domain without shortname host | Yes | Custom may work via `upstream-vhost`; platform shortname 404 | Yes | Fragile (Banditos class) |
| + RTMPS | Yes | Yes | Yes | Yes + social restream |

## Reference tenants

| Shortname | Pattern | Notes |
| --- | --- | --- |
| `expertcoffee` | Shortname-only | Host in prod/QA `1-nginx-ingress.yml` |
| `banditosinc` | Custom domain | Prod `live.banditosinc.com` ingress exists; shortname host missing (pre-2574); no QA ingress (pre-2573); no RTMPS |

## Automation vs manual

| Step | Automate? | Rationale |
| --- | --- | --- |
| Shortname / ChannelInfo / IVS / Daily | Yes (app) | Already in BusinessService |
| Shopify public-app approve | Yes (2716) | Removes 24h private-app wait |
| Getting Started / first event | Yes (2716) | Product time-to-live |
| Ingress YAML generation | Partial (2575) | Generator + human PR |
| Argo/gitops apply | Manual | Ops review required (epic OOS) |
| Merchant DNS CNAME | Manual (merchant) | Outside our DNS |
| RTMPS manifests | Template + manual | Only when restream needed |
| Bedrock agent | Later (2790) | Not required for 2.2.0 MVP |

## Reviewers

- [ ] Engineer
- [ ] Ops / platform

## Related deliverables

- Runbook: [merchant-onboarding-runbook.md](merchant-onboarding-runbook.md)
- Banditos GoML: [banditos-goml-onboarding-checklist.md](banditos-goml-onboarding-checklist.md)
- Tools: `tools/new-merchant-ingress.ps1`, `tools/validate-merchant-onboarding.ps1`
