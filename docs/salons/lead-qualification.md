# Salon Lead Qualification

## Goal

Find salon and barber leads that can be sourced, validated, and reached automatically.

## Hard Filters

A lead should pass only if all of these are true:

- `website` is blank or missing
- business is single-location
- category matches salon/barber keywords
- at least one async channel is validated
- recent social activity exists within 90 days

## Target Categories

Primary keywords:

- `hair salon`
- `beauty salon`
- `barber shop`
- `barbershop`

Secondary keywords to test later:

- `hairdresser`
- `blow dry bar`
- `lash studio`
- `brow salon`

Not included by default:

- nail salons
- medspas
- tattoo shops
- massage studios

## Quality Filters

Recommended first-pass quality rules:

- `rating >= 4.4`
- `reviews_count >= 20`
- at least 5 usable photos
- social page has recent activity
- visuals are clear enough to build a strong preview

These are soft filters, not permanent hard gates.

## Search Strings

### Google Maps / Apify

Use:

```text
hair salon
beauty salon
barber shop
```

### Async Channel Discovery

Search Google for:

```text
"{business_name}" "{city}" instagram
"{business_name}" "{city}" facebook
```

Fallback only if needed:

```text
"{business_name}" "{city}" site:instagram.com
"{business_name}" "{city}" site:facebook.com
```

## Instagram Validation

Instagram is especially valuable for this niche because bios often include:

- phone number
- address
- booking language
- city or neighborhood

Strong validation signals:

- username or full name matches the business name
- bio contains the same phone number as Google Maps
- bio contains the same address or city
- `isBusinessAccount = true`
- recent posts exist

Reject if:

- it is a location page
- it belongs to an individual stylist with no clear business ownership
- it has no real business signals

## Facebook Validation

Facebook is still useful when Instagram is weak.

Strong validation signals:

- page name matches the business
- recent posts exist
- city or address matches
- page identity is clearly the business, not a community post

Reject if:

- page is private or unavailable
- page is stale and inactive
- identity is ambiguous

## Multi-Location Exclusions

Skip if any of these are true:

- multiple Google Maps results with the same core business name
- chain indicators are present (`Great Clips`, `Sport Clips`, `Supercuts`, `Ulta`)
- social page title includes a location suffix and sibling locations exist
- Google search surfaces multiple distinct addresses for the same brand

Flag for review if the evidence is weak.

## What A High-Quality Lead Looks Like

The best salon/barber lead usually has:

- no website
- 1 validated Instagram or Facebook profile
- 20+ reviews
- 4.4+ rating
- recent posting activity
- enough visual content to produce a polished preview
- an owner-operated feel rather than a chain feel

## Output States

- `qualified`
- `phone_only`
- `candidate_rejected`
- `multi_location`
- `needs_review`

## Summary

For this niche, the ideal V1 lead is:

`single-location salon or barber + no website + active Instagram or Facebook + good reviews + enough visuals to make the preview feel real`
