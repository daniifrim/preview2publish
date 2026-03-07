# Preview2Publish - Automated Website Sales Pipeline

## Project Overview

Preview2Publish is a fully automated pipeline that scrapes local businesses without websites, generates preview sites with walkthrough videos, pitches via cold email, collects Stripe payment, and publishes automatically within 24 hours.

**Owner:** Dani / ifrim.tech  
**Goal:** Zero manual intervention from lead scraping to live publication

### Key Features
- Apify Google Maps scraper for lead ingestion
- AI-generated factual websites (anti-hallucination enforced)
- Playwright video walkthroughs
- Stripe Checkout payment processing
- Automated VPS deployment and publishing

---

## Current Implementation Status

**Phase:** Foundation (0% complete)

| Component | Status | Notes |
|-----------|--------|-------|
| Ralph TUI System | ✅ Complete | AI agent orchestration with Docker sandbox |
| Testing Config | ✅ Ready | Playwright E2E + Vitest configured in `lib/` |
| Agent Skills | ✅ Installed | 10 specialized modules in `.agent/skills/` |
| PRD/Specs | ✅ Complete | Full spec in `REQUIREMENTS.md` and `.agent/prd/PRD.md` |
| Database (SQLite) | ❌ Not started | Schema defined in PRD, not created |
| Lead Ingestion | ❌ Not started | No Apify integration |
| Site Generation | ❌ Not started | No templates, no OpenCode integration |
| Video Rendering | ❌ Not started | No Playwright recording implementation |
| Email Outreach | ❌ Not started | No SMTP/SES integration |
| Stripe Integration | ❌ Not started | No checkout or webhook handler |
| VPS Deployment | ❌ Not started | No deployment scripts |
| n8n Workflows | ❌ Not started | No automation workflows |
| Source Code | ❌ Not started | No `src/` directory exists |

---

## Architecture

### Infrastructure

```
Mac Mini (Development/Orchestration)
├── n8n              - Workflow automation, job scheduling
├── SQLite           - Local database (leads, jobs, payments, audit)
├── OpenCode         - AI agent for site generation
├── Playwright       - Browser automation for video recording
└── ffmpeg           - Video encoding

VPS (ifrim.tech - Production Hosting)
├── Nginx            - Web server
├── /preview/        - Watermarked preview sites
├── /websites/       - Live published sites
└── /previews/videos/ - Walkthrough videos

External Services
├── Apify            - Google Maps scraper (lead ingestion)
├── Stripe           - Payment processing
└── SMTP/SES         - Email delivery
```

### URLs
- Preview: `https://webpreview.ifrim.tech/{slug}`
- Live: `https://ifrim.tech/websites/{slug}`
- Video: `https://ifrim.tech/previews/videos/{slug}.mp4`
- Webhook: `https://ifrim.tech/webhooks/stripe`

---

## Tech Stack

### Backend
- **Runtime:** Node.js / Bun
- **Database:** SQLite (better-sqlite3 or sqlite3)
- **Orchestration:** n8n (workflow automation)
- **AI Agent:** OpenCode with Alibaba quota
- **Browser:** Playwright (video recording, QA testing)

### Frontend
- **Framework:** Vite + React (planned)
- **Styling:** Tailwind CSS (planned)
- **Templates:** 3 category templates (salon, barber, home service)

### External APIs
- **Apify:** Google Maps Scraper actor
- **Stripe:** Checkout Sessions + Webhooks
- **Email:** SMTP/SES via n8n

---

## Project Structure

```
preview2publish/
├── .agent/              # Ralph agent system
│   ├── prd/            # Product requirements
│   │   └── PRD.md      # Full PRD with database schema
│   ├── logs/           # Execution logs
│   ├── history/        # Session history
│   ├── screenshots/    # UI screenshots
│   ├── tasks/          # Task definitions
│   └── skills/         # Agent skill modules (10 installed)
│
├── scripts/            # Ralph TUI system
│   └── lib/           # Shell script modules (15 files)
│       ├── args.sh
│       ├── cleanup.sh
│       ├── constants.sh
│       ├── display.sh
│       ├── logging.sh
│       ├── notify.sh
│       ├── output.sh
│       ├── preflight.sh
│       ├── preview.sh
│       ├── promise.sh
│       ├── spinner.sh
│       ├── terminal.sh
│       └── timing.sh
│
├── lib/               # Testing configuration
│   ├── playwright.config.ts
│   └── vitest.config.ts
│
├── src/               # Source code (NOT YET CREATED)
│   ├── db/           # Database layer
│   ├── pipeline/     # Pipeline jobs
│   ├── templates/    # Site templates (SalonTemplate.jsx, BarberTemplate.jsx, HomeServiceTemplate.jsx)
│   ├── customizations/ # Per-site template overrides (src/customizations/{slug}/)
│   └── api/          # API routes
│
├── specs/            # Generated markdown specs (git tracked)
├── dist/             # Built HTML sites (git tracked)
├── assets/           # Downloaded and optimized photos (git ignored)
│
├── docs/               # Pipeline documentation
│   ├── lead-qualification-pipeline.md  # V1 lead qualification process
│   ├── qualified-lead-schema.md        # Lead data structure
│   ├── phone-outreach-strategy.md      # Phone-based outreach (secondary)
│   ├── artifact-management-strategy.md # Specs/build artifact lifecycle
│   └── salons/                         # Salon/barber V1 niche docs
│
├── ralph.sh           # Main Ralph orchestration script
├── REQUIREMENTS.md    # Full PRD v3 (753 lines)
├── AGENTS.md          # This file
└── CLAUDE.md          # Claude-specific instructions
```

---

## Documentation

| Doc | Purpose |
|-----|---------|
| `docs/lead-qualification-pipeline.md` | V1 lead qualification process - how to find businesses with async channels |
| `docs/qualified-lead-schema.md` | Data structure for qualified leads |
| `docs/phone-outreach-strategy.md` | Phone-based outreach (secondary/experimental, not V1) |
| `docs/artifact-management-strategy.md` | How to store, version, and clean up generated artifacts (specs, source code, HTML) |
| `docs/salons/` | Salon/barber V1 strategy, qualification, and upsell docs |

**V1 Approach:** Focus on single-location salons and barbers with no website and at least one validated async channel (email, Facebook, Instagram). Phone-only leads are skipped for V1.

---

## Development Commands

### Ralph TUI System
```bash
# Run Ralph with default max iterations (10)
./ralph.sh

# Run Ralph for one iteration
./ralph.sh --once

# Run Ralph with custom max iterations
./ralph.sh --max-iterations 20
./ralph.sh 20  # shorthand
```

### Testing
```bash
# Run unit tests (Vitest)
cd lib && npm test

# Run E2E tests (Playwright)
cd lib && npx playwright test

# Run tests in Docker sandbox
# (configured for arm64 emulation)
```

### Docker Sandbox
```bash
# Authenticate Claude inside sandbox
docker sandbox run claude . --

# Run with specific model
docker sandbox run claude . -- --model opus
```

---

## Database Schema

Defined in `REQUIREMENTS.md` and `.agent/prd/PRD.md`:

### Tables
- `leads` - Business data, pipeline state, assets, Stripe info
- `jobs` - Idempotent job processing with retry logic
- `payments` - Stripe webhook deduplication
- `messages` - Email tracking with duplicate prevention
- `audit_log` - All state changes for compliance

### Lead Status Flow
```
pending → enriched → spec_ready → generating → preview_ready 
→ pitched → paid → publish_scheduled → published_live

Alternative paths:
- pending → blocked (after 3 failed attempts)
- pitched → expired (after 30 days unpaid)
```

### Job Types
- `enrich_lead` - Download photos, reviews, extract facts
- `generate_spec` - Create JSON spec from Apify data
- `build_site` - Generate HTML from template + spec
- `qa_site` - Validate against QA gates
- `deploy_preview` - rsync to VPS
- `render_video` - Playwright + ffmpeg recording
- `send_email` - SMTP/SES outreach
- `record_payment` - Stripe webhook processing
- `schedule_publish` - Create publish job
- `publish_live` - Copy preview to live, remove watermark

---

## Quality Standards

### Code Organization
- **File size:** 200-300 lines max
- **Reuse first:** Search before creating new code
- **Extract duplicates:** Don't copy-paste
- **Split by responsibility:** One module = one concern

### Code Style
- Clear code over inline comments
- Block comments at method top
- Conventional Commit format

### Testing Requirements
- Unit tests (Vitest)
- E2E tests (Playwright)
- Type checking
- Lint checking
- Smoke testing with Playwright
- Screenshot verification

### Anti-Hallucination Rules (Strict)

**Allowed sources ONLY:**
- Apify extracted facts
- Business reviews (verbatim quotes)
- Business category templates
- Google Business photos

**Strictly prohibited:**
- Invented years in business
- Invented awards, claims, guarantees
- Invented service coverage areas
- Invented customer testimonials
- Generic placeholder text

### QA Gates (All Must Pass)

- [ ] Required sections: Hero, Services, Reviews, Hours, Contact, Map
- [ ] Phone number above fold
- [ ] Primary CTA button above fold
- [ ] Address present and accurate
- [ ] Reviews from source text only (verbatim)
- [ ] No broken internal links
- [ ] No `[INSERT]` or `[PLACEHOLDER]` text
- [ ] Business name in H1 and page title
- [ ] Mobile responsive (Playwright verified)
- [ ] Watermark overlay present
- [ ] `X-Robots-Tag: noindex, nofollow` header
- [ ] Stripe CTA button with correct URL

---

## Implementation Phases

### Phase 1: Foundation (Week 1) - NOT STARTED
- [ ] Set up SQLite schema
- [ ] Configure VPS with Nginx
- [ ] Set up Stripe webhook endpoint
- [ ] Configure n8n on Mac Mini
- [ ] Test Apify → SQLite ingestion

### Phase 2: Site Generation (Week 2) - NOT STARTED
- [ ] Build 3 base templates
- [ ] Implement OpenCode integration
- [ ] Build QA checklist validation
- [ ] Test preview deployment

### Phase 3: Video & Outreach (Week 3) - NOT STARTED
- [ ] Build Playwright video recorder
- [ ] Set up email provider
- [ ] Configure outreach domain
- [ ] Test full pipeline end-to-end

### Phase 4: Payment & Publish (Week 4) - NOT STARTED
- [ ] Integrate Stripe Checkout
- [ ] Build webhook handler
- [ ] Implement publish workflow
- [ ] Test payment → live flow

### Phase 5: Polish & Launch (Week 5) - NOT STARTED
- [ ] Add monitoring dashboard
- [ ] Configure daily send limits
- [ ] Warm up email domain
- [ ] Launch with small batch

---

## Next Steps

1. **Create `src/` directory structure** for application code
2. **Implement SQLite database layer:**
   - Create schema migration script
   - Build connection/ORM layer
   - Implement CRUD operations for all tables
3. **Set up development environment:**
   - Install Node.js dependencies
   - Configure environment variables
   - Set up local development server
4. **Begin Phase 1 implementation:**
   - Start with database schema creation
   - Test with sample lead data
   - Build foundation for pipeline jobs

---

## Important Files

| File | Purpose |
|------|---------|
| `REQUIREMENTS.md` | Full PRD with complete spec (753 lines) |
| `.agent/prd/PRD.md` | Product requirements document |
| `ralph.sh` | Main AI agent orchestration script |
| `lib/playwright.config.ts` | E2E testing configuration |
| `lib/vitest.config.ts` | Unit testing configuration |
| `.agent/STEERING.md` | Docker sandbox setup instructions |
| `.agent/PROMPT.md` | Ralph agent execution workflow |

---

## Success Metrics

### Pipeline Health
- [ ] Pipeline runs nightly with zero manual input
- [ ] 20-30 leads processed per night
- [ ] Preview site live within 15 minutes per lead
- [ ] Zero duplicate emails
- [ ] Zero duplicate payments

### Quality Gates
- [ ] 100% of preview sites pass QA
- [ ] 0% hallucinated claims
- [ ] 100% of live sites have watermark removed
- [ ] 100% of preview sites have noindex headers

### Business Metrics
- [ ] Stripe → site unlock within 24h
- [ ] At least 1 paying client in first 2 weeks
- [ ] Email delivery rate > 95%
- [ ] Bounce rate < 5%

---

## Context for AI Agents

When working on this project:

1. **Read the PRD first:** `REQUIREMENTS.md` contains complete specifications
2. **Check implementation status:** Most components are not yet built
3. **Follow anti-hallucination rules:** Only use factual data from Apify
4. **Test everything:** Write tests before marking work complete
5. **Use Ralph system:** Leverage existing orchestration for AI agent loops
6. **Start with database:** Foundation work begins with SQLite schema
7. **Refer to agent skills:** `.agent/skills/` has specialized modules for testing, DB work, code review

---

## Target Market

**Current V1 Niche:**
- Beauty salons / Barbers

**Later Expansion Niche:**
- Home services (plumbers / HVAC / electricians)

**Current V1 Geography:**
- US mid-sized towns (100k-500k population)

**Future Test Geography:**
- Europe / WhatsApp-heavy markets after the US salon workflow is proven

**Apify Filters:**
- Keywords: `"hair salon"` OR `"beauty salon"` OR `"barber shop"` + city
- Website filter: empty website field
- Qualification: validated Facebook or Instagram preferred
- Exclusion: skip obvious multi-location brands
