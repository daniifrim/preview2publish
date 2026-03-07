# Phone Outreach Strategy

> **Note:** This is NOT the V1 approach. V1 uses async-channel-first qualification. See `docs/lead-qualification-pipeline.md`.
>
> This document describes a phone-based outreach lane for future use or manual/experimental scenarios.

## Context

For V1, the pipeline qualifies leads that have at least one async channel (email, Facebook, Instagram). Phone-only leads are skipped.

This document describes an alternative approach for phone-only leads, which requires manual intervention or experimental automation.

## Goal

Reach local US businesses that have no website and no usable async channel, using phone numbers scraped from Google Maps.

## Autopilot Constraint

If the system must run on full autopilot for a low-ticket offer, phone-only leads are a poor default.

For a $200 product, the project should avoid workflows that require manual calls to qualify or close leads.

That changes the recommended v1 rule:

- do not make phone-only leads the core acquisition path
- prioritize leads with at least one async outreach channel
- treat phone as a fallback or later-stage experiment, not the default engine

Async channels for v1:

- email
- contact form
- Facebook page
- Instagram profile
- later, WhatsApp in selected markets

## Core Decision

Do not build the first outreach system around cold email, cold automated SMS, or outbound iMessage.

The recommended default is:

1. Scrape and enrich the lead.
2. Validate and classify the phone number.
3. Call first during business hours.
4. Ask for permission to text a short follow-up.
5. Send SMS only after permission or other clear inbound engagement.
6. Use social DM as a fallback when the business is active on Facebook or Instagram.

## Why This Is The Default

- Many no-website leads do not have an email to enrich from a site.
- Google Maps phone numbers are often the only reachable contact path.
- A live call can verify whether the number reaches the owner, manager, front desk, landline, or a dead end.
- SMS is operationally strong after consent, but cold A2P texting to scraped US numbers creates legal and carrier-filter risk.
- Outbound iMessage is not a realistic acquisition channel for this workflow.

## Channel Strategy

### 1. Call First

Use a short manual or human-assisted call as the first touch.

Call goals:

- verify the line works
- identify the owner or manager
- confirm the best callback number
- ask for permission to send one short text follow-up

Suggested ask:

"Can I text you a two-line summary?"

### 2. Permission-Based SMS

Use SMS only when one of these is true:

- the contact explicitly says it is okay to text
- the contact calls back and continues the conversation
- the contact texts first

SMS rules:

- use registered sending infrastructure such as 10DLC or verified toll-free
- identify the sender clearly
- keep the first text plain text
- avoid links in message one
- include opt-out handling

### 3. Social DM Fallback

If the business has no website but is active on Facebook or Instagram, use DM as a fallback path.

For the current V1 niche, this is most relevant for salons and barbers.

Best fit:

- salons and barbers
- owner-operated local shops
- selected restaurants
- future home-service experiments with strong social presence

Only use this when the business has recent activity and the profile clearly belongs to the business.

### 4. WhatsApp As A Small Test Lane

WhatsApp is not the default US outreach channel.

Only test it when:

- the number validates on WhatsApp
- the business or owner is likely to use it
- the contact asks to continue there

### 5. Do Not Use Outbound iMessage

Do not build around outbound iMessage.

Reason:

- Apple business messaging is effectively inbound and user-initiated
- it is not a dependable cold-outreach rail for scraped local business leads

## Lead Routing Rules

Every lead should be classified before outreach.

Required routing fields:

- `phone_e164`
- `phone_line_type` (`mobile`, `landline`, `voip`, `unknown`)
- `sms_allowed`
- `whatsapp_present`
- `facebook_url`
- `instagram_url`
- `preferred_channel`
- `owner_name`
- `owner_role`
- `outreach_status`
- `last_call_at`
- `last_sms_at`
- `last_dm_at`
- `opt_out_at`

Recommended routing logic:

- `mobile + sms_allowed = true` -> SMS follow-up allowed
- `landline` -> call only
- `unknown` -> call first, no automated text
- `active social profile` -> DM fallback available
- `whatsapp_present + explicit preference` -> WhatsApp test lane

## Recommended Workflow

1. Scrape the business from Google Maps.
2. Pull reviews and business details for personalization.
3. Normalize the phone number to E.164.
4. Validate line type.
5. Enrich social profiles if available.
6. Score the lead for owner-operated fit.
7. Place the first call during local business hours.
8. Record the outcome:
   - connected
   - voicemail left
   - bad number
   - wrong contact
   - call back requested
   - text permission granted
   - do not contact
9. If permission is granted, send one short SMS follow-up.
10. If unreachable by phone and active on social, try one DM.

## Apify Actors To Use

### Core Lead Source

- `compass/crawler-google-places`
- `compass/google-maps-extractor`

### Review And Personalization

- `compass/Google-Maps-Reviews-Scraper`

### Phone Validation

- `tomba-io/phone-validator`
- `vivid_astronaut/phone-validator`

### WhatsApp Validation

- `clearpath/whatsapp-phone-number-validator-api`

### Social Fallback Discovery

- `apify/facebook-posts-scraper`
- `apify/instagram-profile-scraper`
- `apify/instagram-scraper`

### Prototyping Only

- `alizarin_refrigerator-owner/twilio-api-actor`

Use Apify for discovery, enrichment, validation, and segmentation. Prefer direct provider APIs for production sending.

## What Not To Build First

- cold automated SMS to all scraped numbers
- outbound iMessage automation
- ringless voicemail workflows
- prerecorded voice workflows
- any workflow that treats a public business number as blanket texting consent

## Compliance Notes

- Public business phone numbers are not the same as SMS consent.
- Cold phone outreach is generally more workable than cold automated texting for this use case.
- Carrier filtering risk rises fast with templated, link-heavy, or unregistered SMS traffic.
- Opt-out and do-not-contact handling must be immediate and persistent.

This project should use a compliance-first rule:

`call first, capture permission, then text`

## Suggested Initial Metrics

- connect rate
- owner reached rate
- text permission rate
- SMS reply rate
- DM reply rate
- bad number rate
- opt-out rate
- booked-call rate
- paid conversion rate by first-touch channel

## Implementation Direction

The first implementation should focus on:

1. phone normalization and line-type validation
2. call outcome tracking
3. SMS permission state
4. social fallback enrichment
5. minimal compliant SMS follow-up after permission

This keeps the system simple and aligned with the strongest current recommendation: phone-first outreach with permission-based messaging.
