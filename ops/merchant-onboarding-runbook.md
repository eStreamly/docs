# Merchant onboarding runbook (ESTREAMLY-2572)

**Epic:** [ESTREAMLY-2569](https://streamifyshop.atlassian.net/browse/ESTREAMLY-2569)  
**Release:** 2.2.0

## Checklist (every new merchant)

### A. App / database

1. Merchant completes onboard (or Super Admin completes onboarding APIs).
2. Confirm DB: `Shortname`, `IsCompleted`, `IsApproved`, `DomainUrl` (if custom), IVS/`RtmpServerConfig`, Daily room as needed.
3. Shopify: store connected; product sync allowed when approved.

### B. Ingress (mandatory shortname)

**Always** add `{shortname}.estreamly.com` (prod) or `{shortname}.estreamlyqa.com` (QA) to the shared ingress — even if a custom domain will exist.

```powershell
# Generate YAML (does not apply). Scripts live in workspace tools/ and docs/tools/.
.\tools\new-merchant-ingress.ps1 -Shortname acme -Env qa
.\tools\new-merchant-ingress.ps1 -Shortname acme -Env prod -CustomHost live.acme.com
# Or from docs repo: .\docs\tools\new-merchant-ingress.ps1 ...
```

1. Copy shortname host rule into:
   - QA: `estreamly-aws-eks/src/namespace/estreamly-app-dev/ingress/1-nginx-ingress.yml`
   - Prod: `estreamly-aws-eks/src/namespace/estreamly-app/ingress/1-nginx-ingress.yml`
2. If custom domain: add file from template `estreamly-aws-eks/templates/ingress/custom-domain-ingress.yml.tmpl` under the env ingress folder (e.g. `20-nginx-{shortname}-ingress.yml`).
3. Open PR in `estreamly-aws-eks`; merge; wait for Argo/gitops sync.
4. Validate:

```powershell
.\tools\validate-merchant-onboarding.ps1 -Shortname acme -Env qa
```

### C. DNS (merchant handout)

| Goal | Merchant action |
| --- | --- |
| Custom live URL | CNAME `live.example.com` → `{shortname}.estreamly.com` (prod) or agreed QA target |
| Videos URL (if used) | CNAME `videos.example.com` → same shortname host |

Platform tenants using only `{shortname}.estreamly.com` need no merchant DNS.

Certs for `*.estreamly.com` / `*.estreamlyqa.com` are platform-managed. Custom hosts rely on existing ingress TLS behavior for that cluster.

### D. RTMPS (only if social restream)

Follow [templates/rtmps/README.md](../../estreamly-aws-eks/templates/rtmps/README.md):

1. Copy deployment/service under `src/rtmps/stream/{shortname}/`.
2. Add stunnel/nginx configmap entries in kustomize overlays.
3. Ensure ArgoCD app-of-apps includes the merchant.
4. Skip entirely if merchant does not restream (e.g. Banditos today = N/A).

### E. Post-onboard smoke

- [ ] `https://{shortname}.estreamlyqa.com` or `.estreamly.com` → portal 200
- [ ] Custom host 200 if configured
- [ ] Broadcaster go-live smoke (livestream merchants)
- [ ] Embed/campaign URLs use correct `DomainUrl`

## Templates

| Template | Location |
| --- | --- |
| Shortname host snippet | `estreamly-aws-eks/templates/ingress/shortname-host-snippet.yml.tmpl` |
| Custom domain ingress | `estreamly-aws-eks/templates/ingress/custom-domain-ingress.yml.tmpl` |
| RTMPS checklist | `estreamly-aws-eks/templates/rtmps/README.md` |

## Dry-run: fictional merchant `acme` (QA)

1. Assume app onboarding created Shortname `acme`.
2. Ran `.\tools\new-merchant-ingress.ps1 -Shortname acme -Env qa -OutDir $env:TEMP\acme-ingress`.
3. Would paste shortname rule into QA `1-nginx-ingress.yml`.
4. No custom host / no RTMPS for this dry-run.
5. Would validate with `validate-merchant-onboarding.ps1 -Shortname acme -Env qa` after gitops apply.

**Result:** Runbook steps complete without missing infra classes (shortname mandatory; custom/RTMPS optional). Attach generator output to ESTREAMLY-2572 when executing for real.

## Banditos notes

See [banditos-goml-onboarding-checklist.md](banditos-goml-onboarding-checklist.md).

## Out of scope

Fully automatic Argo apply without human PR review.
