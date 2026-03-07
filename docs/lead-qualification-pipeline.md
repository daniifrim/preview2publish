# Lead Qualification Pipeline

> Current V1 niche: `salons + barbers`.
>
> Niche-specific notes live in `docs/salons/README.md`, `docs/salons/lead-qualification.md`, and `docs/salons/offer-and-upsells.md`.

## Goal

Keep V1 fully automatable.

Because the offer is low-ticket (`$200`), the pipeline should only generate and pitch previews for leads that:

- are in the salon/barber niche
- have no website
- are single-location
- have at least one validated async outreach channel

## Why Salons And Barbers

Salons and barbers are the best current fit for the pipeline because they usually:

- already use Instagram, Facebook, and Google Maps as their public storefront
- are owner-operated and single-location more often than chains or service fleets
- have strong visual assets for site generation
- have an obvious website CTA: `book an appointment`
- have a natural automation upsell path after the site is live

## V1 Qualification Rule

A lead is eligible for V1 only if ALL of these are true:

1. `category_match` is true for salon/barber keywords
2. `website` is empty or missing
3. `is_multi_location` is false or unknown with low confidence
4. at least one async channel is validated:
   - `email`
   - `contact_form_url`
   - `facebook_url`
   - `instagram_url`
5. the validated social profile has recent activity within 90 days

Recommended quality filters for the first outreach batches:

- `rating >= 4.4`
- `reviews_count >= 20`
- at least 5 usable photos from Google Maps or social

If a lead is phone-only, multi-location, or inactive on social, skip it for V1.

## Phase 1: Scrape Google Maps

### Actor

`compass/crawler-google-places`

### Working Input

```json
{
  "searchStringsArray": ["hair salon", "beauty salon", "barber shop"],
  "locationQuery": "Chattanooga, TN, USA",
  "website": "withoutWebsite",
  "maxCrawledPlacesPerSearch": 20,
  "language": "en",
  "scrapePlaceDetailPage": true,
  "maxImages": 6,
  "maxReviews": 3
}
```

### Key Parameters

- `website: "withoutWebsite"` - only businesses with no website
- `scrapePlaceDetailPage: true` - needed for photos, hours, and review snippets
- `maxImages` - needed for visual previews
- `maxReviews` - useful for factual copy and outreach personalization

### Output Fields Used

- `title`
- `phone`, `phoneUnformatted`
- `address`, `city`, `state`, `postalCode`
- `location.lat`, `location.lng`
- `totalScore`, `reviewsCount`
- `openingHours`
- `categories`, `categoryName`
- `imageUrl`, `imageUrls`
- `reviews`
- `url`

### What Does Not Work Reliably

The actor's `scrapeContacts` and `scrapeSocialMediaProfiles` features are website-driven.

For businesses without websites, those fields often come back empty.

Treat Google Maps as the lead source, not the final async-channel source.

## Phase 2: Find Async Channels

Since built-in contact enrichment is weak for no-website leads, search Google for the business name plus city and the social platform name.

### Actor

`apify/google-search-scraper`

### Query Strategy

Use these queries first:

```text
"{business_name}" "{city}" instagram
"{business_name}" "{city}" facebook
```

Use these only as fallbacks:

```text
"{business_name}" "{city}" site:instagram.com
"{business_name}" "{city}" site:facebook.com
```

### Why This Matters

- direct `instagram` search tends to return real profile pages
- `site:instagram.com` often returns location pages and post URLs
- Facebook candidate discovery is usually easier than Instagram for this niche

### Output Fields Used

- `organicResults[].url`
- `organicResults[].title`
- `organicResults[].description`
- `organicResults[].followersAmount`
- `organicResults[].channelName`

## Phase 3: Validate Instagram Profiles

### Actor

`apify/instagram-profile-scraper`

### Validation Criteria

An Instagram profile is valid when all of these are true:

1. it resolves to a real profile
2. it is not a location page or post URL
3. the business name matches strongly
4. the bio, phone, or address matches the Google Maps lead
5. it has recent posts

### Strong Signals

- exact or near-exact business name in `fullName` or username
- phone number in bio matches Google Maps
- address or city in bio matches Google Maps
- `isBusinessAccount = true`
- recent posts exist

### Hard Rejects

- URL contains `/explore/locations/`
- username resolves but belongs to a person, not the business
- no posts and no business signals

### Example

`Splash Salon` validated strongly because `@splashsalonchatt` included both the exact phone number and the exact address in the bio.

## Phase 4: Validate Facebook Pages

### Actor

`apify/facebook-posts-scraper`

### Validation Criteria

A Facebook page is valid when all of these are true:

1. the page loads
2. the page belongs to the business
3. it has recent posts
4. the city, phone, or page identity matches the Google Maps lead

### Strong Signals

- exact business name match
- matching phone number
- matching city or address
- recent posts with engagement
- stable page identity, not a generic community page

### Common Failure Modes

- page is private or unavailable
- page exists but has not posted in years
- page name matches loosely but identity is unclear

### Example

`The Jagged Edge Hair Salon` validated because the page resolved, the business identity matched, and recent posts were present.

## Phase 5: Detect Single-Location Vs Multi-Location

V1 should skip multi-location businesses.

### High-Confidence Multi-Location Signals

- Google Maps returns multiple businesses with the same core name in the same metro
- the social page title includes a location suffix and multiple sibling locations exist
- Google search results show several distinct addresses for the same brand
- known chain/franchise brand terms are present

### Low-Confidence Signals

- directional suffixes like `East`, `North`, `Downtown`
- numbered names
- neighborhood references without supporting evidence

### Working Rule

- `high confidence` -> skip for V1
- `low confidence` -> flag `needs_review`
- `none` -> continue

## Phase 6: Score And Classify

### Instagram Confidence

- name match: `+0.35`
- city or neighborhood match: `+0.20`
- phone or address match: `+0.30`
- recent posts: `+0.15`

### Facebook Confidence

- page name match: `+0.35`
- city match: `+0.20`
- phone or address match: `+0.30`
- recent posts: `+0.15`

### Thresholds

- `>= 0.80` -> validated
- `0.60 - 0.79` -> `needs_review`
- `< 0.60` -> reject

### Lead Statuses

| Status | Meaning | Next Action |
|--------|---------|-------------|
| `qualified` | Single-location salon/barber with validated async channel | Add to outreach queue |
| `phone_only` | No validated async channel | Skip V1 |
| `candidate_rejected` | Social candidate found but failed validation | Skip V1 |
| `multi_location` | Multiple locations detected | Skip V1 |
| `needs_review` | Ambiguous match or weak signal | Manual review |

## Current Learnings

From the Chattanooga tests so far:

- direct Instagram profile search works better than guessed usernames
- `site:instagram.com` often surfaces location pages, not reachable profiles
- salons/barbers produce cleaner async-channel matches than phone-first service trades
- multi-location filtering matters because small local chains look reachable but are harder to close on a `$200` site offer

Validated salon examples:

- `Splash Salon` -> Instagram validated with exact phone + address match
- `The Jagged Edge Hair Salon` -> Facebook validated with recent activity

## Data To Store

- `business_name`
- `category_name`
- `phone`, `phone_formatted`
- `address`, `city`, `state`, `postal_code`
- `rating`, `reviews_count`
- `facebook_url`, `facebook_confidence`, `facebook_last_post_at`
- `instagram_url`, `instagram_confidence`, `instagram_last_post_at`
- `is_multi_location`, `multi_location_confidence`, `multi_location_evidence`
- `v1_qualified`, `qualification_status`, `qualification_notes`

See `docs/qualified-lead-schema.md` for the full record shape.

## Apify Actors Summary

- `compass/crawler-google-places` - lead discovery
- `apify/google-search-scraper` - social candidate discovery
- `apify/facebook-posts-scraper` - Facebook validation
- `apify/instagram-profile-scraper` - Instagram validation
- `clearpath/whatsapp-phone-number-validator-api` - future non-US experiment lane

## Cost Estimate

Approximate cost per 100 leads:

- Google Maps scrape: `~$0.40`
- Google Search lookup: `~$0.05`
- Facebook validation: `~$0.50`
- Instagram validation: `~$0.20`
- total: `~$1.15`

## Summary

The current V1 process is:

1. scrape salon/barber leads with no website
2. search Google for Facebook and Instagram candidates
3. validate those profiles
4. skip phone-only and multi-location businesses
5. queue only validated, single-location leads for outreach
