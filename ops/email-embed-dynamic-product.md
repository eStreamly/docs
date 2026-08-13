# Dynamic product video in email

Use **Admin → Embed in Email → By Product → Template / variable PID** when one email template should show different product videos per recipient (abandoned cart, browse abandon, catalog feed, etc.).

## How it works

1. Merchant copies an HTML snippet with an ESP personalization token in `pid` (and in the thumbnail URL).
2. At send time the ESP replaces the token with the Shopify / BigCommerce product id for that recipient or product block.
3. The email image loads from `GET /api/Embed/email-thumbnail?channel={shortname}&pid={id}&filterBy=product` (302 to the best GIF/still).
4. Click opens `/embedded-play?...&pid={id}&filterBy=product&channel={shortname}` with **no** hardcoded `v=`. The player loads the first public video tagged to that product.

eStreamly does **not** store email → product preferences. The ESP already knows which product belongs on each send.

## Prerequisites

- Products synced so `externalProductId` matches the id your ESP injects.
- At least one public video tagged to each product you will personalize.
- Channel shortname / business selected correctly in Embed in Email before copy.

## Admin steps

1. Open **Embed in Email**.
2. Choose **By Product**.
3. Choose **Template / variable PID**.
4. Pick an ESP preset (HubSpot / Klaviyo / Omnisend) or edit the token field to match your platform.
5. Set size, alignment, UTMs as needed.
6. Copy the HTML into your ESP custom HTML block.

**Specific product** mode is unchanged: pick one product and bake a fixed `pid` + thumbnail for a single-SKU campaign.

## Token examples

| ESP | Example token (edit to match your property) |
| --- | --- |
| HubSpot | `{PRODUCTID}` |
| Klaviyo | `{{ event.ProductID }}` |
| Omnisend | `[[product.id]]` |

The token must resolve to the same ecommerce product id eStreamly stores as `externalProductId` (Shopify product id, not GraphQL gid, unless you already sync gids).

## URL contract

Click URL (template mode):

```text
{app}/embedded-play?src=EmbedEmail&businessId={id}&pid={TOKEN}&filterBy=product&channel={shortname}&fromChannelEmbed=true&playerType=vertical
```

Thumbnail URL:

```text
{api}/api/Embed/email-thumbnail?channel={shortname}&pid={TOKEN}&filterBy=product
```

`{TOKEN}` is left unencoded so ESP braces/brackets survive until send-time replacement.

## Fallbacks

| Case | Behavior |
| --- | --- |
| Unknown / untagged product id | Thumbnail endpoint 302s to a placeholder image |
| Click with no videos for `pid` | Player shows “No video for this product” empty state |
| Token not replaced by ESP | Request uses the literal token string; treat as misconfiguration |

## Local preview (no ESP)

### Admin UI

On **Embed in Email → By Product → Template / variable PID**, the page shows an **Email preview** under the generated code. It lists products from the selected store that have an ecommerce product id (external id or SKU) and at least one tagged video, then renders the template with the token replaced for the selected product. This block is hidden in other embed modes.

### Standalone HTML

Use [`docs/local-email-embed-preview.html`](../local-email-embed-preview.html) on your machine only:

1. Copy template HTML from Admin → Embed in Email → By Product → Template / variable PID.
2. Open the preview page in a browser and paste the HTML.
3. Choose the token preset (HubSpot / Klaviyo / Omnisend) and a real product id (e.g. My Store Url SKU `1268`).
4. **Render preview** to see the thumb; **Open click URL** to exercise the player.

## Verify

1. Generate template HTML; confirm copied markup contains your token in both `href` and `img`/`background-image`, and has **no** `&v=`.
2. Manually open the click URL with a real product id that has tagged video → player plays that product’s video (or use the local preview page above).
3. Hit the thumbnail URL with the same id → browser redirects to a GIF/still.
4. Hit both with a nonsense id → placeholder image / empty-state message.
5. Paste into a HubSpot (or target ESP) test send and confirm personalization replaces the token.

## Related tickets

- [ESTREAMLY-2802](https://streamifyshop.atlassian.net/browse/ESTREAMLY-2802) — HubSpot variable PID email embed
- [ESTREAMLY-2587](https://streamifyshop.atlassian.net/browse/ESTREAMLY-2587) — Email + product as dynamic ID (roadmap epic)
