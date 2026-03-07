# Qualified Lead Schema

> See `docs/lead-qualification-pipeline.md` for the generic process and `docs/salons/lead-qualification.md` for the current V1 niche rules.

## Example V1-Qualified Lead

```json
{
  "id": "lead_001",
  "source": "google_maps",
  "scraped_at": "2026-03-07T15:30:00Z",
  "qualified_at": "2026-03-07T15:45:00Z",
  "business": {
    "name": "Splash Salon",
    "vertical": "salon",
    "category": "Hair salon",
    "address": "8643 E Brainerd Rd, Chattanooga, TN 37421",
    "city": "Chattanooga",
    "state": "Tennessee",
    "postal_code": "37421",
    "country": "US",
    "phone": "(423) 892-9929",
    "phone_formatted": "+14238929929",
    "website": null,
    "is_multi_location": false,
    "multi_location_confidence": "none"
  },
  "google_maps": {
    "place_id": "ChIJ...",
    "url": "https://www.google.com/maps/place/...",
    "rating": 4.9,
    "reviews_count": 59,
    "categories": ["Hair salon", "Beauty salon"],
    "opening_hours": {
      "monday": "09:00-18:00",
      "tuesday": "09:00-18:00"
    }
  },
  "async_channels": {
    "email": {
      "address": null,
      "confidence": 0,
      "validated": false
    },
    "facebook": {
      "url": null,
      "confidence": 0,
      "validated": false
    },
    "instagram": {
      "url": "https://www.instagram.com/splashsalonchatt/",
      "username": "splashsalonchatt",
      "confidence": 1.0,
      "validated": true,
      "validated_at": "2026-03-07T15:42:00Z",
      "followers": 490,
      "posts_count": 78,
      "last_post_at": "2026-03-01T12:00:00Z",
      "recent_activity": true,
      "score_breakdown": {
        "name_match": 0.35,
        "city_match": 0.20,
        "phone_or_address_match": 0.30,
        "recent_activity": 0.15
      }
    }
  },
  "qualification": {
    "v1_qualified": true,
    "reachable_channels": ["instagram"],
    "primary_channel": "instagram",
    "status": "qualified",
    "notes": "Instagram profile validated with exact phone and address match."
  },
  "outreach": {
    "status": "pending",
    "assigned_channel": "instagram",
    "attempts": 0,
    "last_attempt_at": null,
    "replied": false
  }
}
```

## Example V1-Ineligible Lead (Phone Only)

```json
{
  "id": "lead_002",
  "business": {
    "name": "Red Bank Barber Shop",
    "vertical": "barber",
    "category": "Barber shop",
    "address": "4105 Dayton Blvd Ste A, Chattanooga, TN 37415",
    "phone": "(423) 877-1911",
    "website": null,
    "is_multi_location": false,
    "multi_location_confidence": "none"
  },
  "async_channels": {
    "email": {
      "address": null,
      "confidence": 0,
      "validated": false
    },
    "facebook": {
      "url": null,
      "confidence": 0,
      "validated": false
    },
    "instagram": {
      "url": null,
      "confidence": 0,
      "validated": false
    }
  },
  "qualification": {
    "v1_qualified": false,
    "reachable_channels": [],
    "status": "phone_only",
    "notes": "No validated async channels found. Skip for V1 autopilot outreach."
  },
  "outreach": {
    "status": "skipped_v1",
    "assigned_channel": null
  }
}
```

## Example V1-Ineligible Lead (Candidate Rejected)

```json
{
  "id": "lead_003",
  "business": {
    "name": "Blue Boy Barber Shop",
    "vertical": "barber",
    "category": "Barber shop",
    "address": "734 E ML King Blvd, Chattanooga, TN 37403",
    "phone": "(423) 756-3716",
    "website": null,
    "is_multi_location": false,
    "multi_location_confidence": "none"
  },
  "async_channels": {
    "instagram": {
      "url": "https://www.instagram.com/blueboybarbershop/",
      "username": "blueboybarbershop",
      "confidence": 0.20,
      "validated": false,
      "validation_error": "wrong_business_identity",
      "notes": "Username resolved, but profile name belonged to a person and had no real business signals."
    }
  },
  "qualification": {
    "v1_qualified": false,
    "reachable_channels": [],
    "status": "candidate_rejected",
    "notes": "Async candidate existed but failed identity validation."
  }
}
```

## Example V1-Ineligible Lead (Multi-Location)

```json
{
  "id": "lead_004",
  "business": {
    "name": "Sample Chain Salon",
    "vertical": "salon",
    "category": "Hair salon",
    "address": "123 Main St, Chattanooga, TN 37421",
    "phone": "(423) 555-0112",
    "website": null,
    "is_multi_location": true,
    "multi_location_confidence": "high",
    "multi_location_evidence": [
      "Google Maps returned 4 locations with the same core name",
      "Google search surfaced multiple distinct addresses",
      "Facebook page title included a location suffix"
    ],
    "locations_found": 4
  },
  "qualification": {
    "v1_qualified": false,
    "reachable_channels": ["facebook"],
    "status": "multi_location",
    "notes": "Validated async channel exists, but the business is multi-location so it is skipped for V1."
  }
}
```

## Required Fields

- `id`
- `business.name`
- `business.vertical`
- `business.category`
- `business.address`
- `business.phone`
- `business.website`
- `qualification.v1_qualified`
- `qualification.status`

## Recommended Fields

- `google_maps.rating`
- `google_maps.reviews_count`
- `async_channels.facebook.validated`
- `async_channels.facebook.last_post_at`
- `async_channels.instagram.validated`
- `async_channels.instagram.last_post_at`
- `outreach.status`

## Multi-Location Fields

- `business.is_multi_location`
- `business.multi_location_confidence`
- `business.multi_location_evidence`
- `business.locations_found`

## Status Values

| Status | Meaning | Next Action |
|--------|---------|-------------|
| `qualified` | Single-location lead with validated async channel | Add to outreach queue |
| `phone_only` | No validated async channel | Skip V1 |
| `candidate_rejected` | Candidate profile found but rejected | Skip V1 |
| `multi_location` | Multiple locations detected | Skip V1 |
| `needs_review` | Ambiguous identity or location count | Manual review |
| `skipped_v1` | Explicitly excluded | None |

## Index Recommendations

- primary index on `qualification.v1_qualified`
- secondary index on `qualification.status`
- index on `business.phone_formatted` for deduplication
- index on `async_channels.facebook.url`
- index on `async_channels.instagram.url`
- index on `outreach.status`
