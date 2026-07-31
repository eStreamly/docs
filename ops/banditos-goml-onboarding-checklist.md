# Banditos Incorporated (GoML) onboarding checklist

**Tickets:** [ESTREAMLY-2573](https://streamifyshop.atlassian.net/browse/ESTREAMLY-2573) (QA), [ESTREAMLY-2574](https://streamifyshop.atlassian.net/browse/ESTREAMLY-2574) (prod)  
**Shortname:** `banditosinc`  
**Custom domain (prod):** `live.banditosinc.com`  
**Vendor metadata S3 key:** `banditosincorporated.json`

## What GoML needs

| Deliverable | QA | Prod |
| --- | --- | --- |
| Storefront / portal URL | `https://banditosinc.estreamlyqa.com` | `https://banditosinc.estreamly.com` and/or `https://live.banditosinc.com` |
| Embed / campaign base | Uses business `DomainUrl` | Confirm DomainUrl = custom live URL if that is the public face |
| Product metadata | S3 key `banditosincorporated.json` readable (see `docs/vendor-s3-product-metadata-access.md`) | Same on prod bucket |
| Streaming | IVS/Daily for shortname if livestream | Same |
| RTMPS / social restream | **N/A** unless GoML requests YouTube/Facebook restream (no gitops today) | Same |
| API / theme | Shopify theme app under `app-wise-shopify-theme-selector/e-streamly-banditos-incorporated/` if used | Confirm with GoML |

## QA steps (2573)

- [ ] App onboarding / business row exists with Shortname `banditosinc`
- [ ] QA shortname host in `estreamly-app-dev/ingress/1-nginx-ingress.yml`
- [ ] Gitops applied; `https://banditosinc.estreamlyqa.com` returns 200
- [ ] DB: DomainUrl, IVS/Daily as required
- [ ] Product metadata access verified for `banditosincorporated.json`
- [ ] Broadcaster go-live smoke (if livestream)
- [ ] GoML workflow exercised; no blocking defects
- [ ] Sign-off comment on ESTREAMLY-2573 (internal owner + GoML)

## Prod steps (2574)

- [ ] QA signed off (2573)
- [ ] `banditosinc.estreamly.com` present in prod `1-nginx-ingress.yml`
- [ ] Existing `20-nginx-banditosinc-ingress.yml` still serves `live.banditosinc.com` with `upstream-vhost: banditosinc.estreamly.com`
- [ ] Merchant DNS CNAME for `live.banditosinc.com` confirmed
- [ ] `https://banditosinc.estreamly.com` and `https://live.banditosinc.com` return 200
- [ ] Embed/campaign links use correct DomainUrl
- [ ] GoML prod E2E documented on ticket
- [ ] Merchant + GoML sign-off comments on ESTREAMLY-2574

## Rollback (custom ingress)

1. Remove or comment out the custom-domain Ingress object for Banditos only (`ingress-nginx-banditosinc-estreamly-app`).
2. Do **not** remove unrelated hosts from `1-nginx-ingress.yml`.
3. Shortname host can remain so `{shortname}.estreamly.com` still works while custom DNS is fixed.
4. Re-apply prior git commit if Argo synced a bad manifest.

## Status log

| Date | Env | Notes |
| --- | --- | --- |
| 2026-07-31 | — | Checklist created; QA/prod ingress changes prepared in gitops |
