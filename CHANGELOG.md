# Project Knowledge Changelog

> Living project state document. Not a git log. Last updated: 2026-03-08

## Current State

Preview2Publish is a fully automated pipeline that scrapes local businesses without websites, generates preview sites with walkthrough videos, pitches via cold email, collects Stripe payment, and publishes automatically within 24 hours.

**Phase:** Foundation (0% complete) - Initial project structure and documentation in place, no implementation code yet.

## Latest Changes

### 2026-03-08

- Initial project setup with complete documentation and infrastructure
- Ralph TUI orchestration system for AI agent loops
- Testing configuration (Playwright E2E + Vitest)
- Complete PRD and requirements documentation
- Agent skills and configuration for development workflow

## Key Files

### Core

- `ralph.sh` - Main AI agent orchestration script with Docker sandbox
- `REQUIREMENTS.md` - Full PRD v3 with database schema and pipeline spec
- `AGENTS.md` - Project overview, status, and AI agent instructions

### Source Code

- `src/db/` - Database layer (skeleton)
- `src/templates/` - Site templates (skeleton)
- `src/customizations/` - Per-site overrides (skeleton)

### Scripts

- `scripts/lib/` - 15 shell modules for Ralph TUI (args, cleanup, display, logging, etc.)

### Testing

- `lib/playwright.config.ts` - E2E testing configuration
- `lib/vitest.config.ts` - Unit testing configuration

### Documentation

- `docs/lead-qualification-pipeline.md` - V1 lead qualification process
- `docs/qualified-lead-schema.md` - Lead data structure
- `docs/artifact-management-strategy.md` - Spec/build artifact lifecycle
- `docs/salons/` - Salon/barber V1 niche strategy docs

## Findings & Learnings

### 2026-03-08

- **Architecture:** SQLite for local persistence, n8n for orchestration, Playwright for video recording
- **Target Market:** US mid-sized towns (100k-500k pop), salons/barbers V1
- **Anti-Hallucination:** Strict rules - only Apify facts, reviews (verbatim), category templates allowed
- **Hosting:** Preview at `webpreview.ifrim.tech/{slug}`, live at `ifrim.tech/websites/{slug}`

## Tech Stack

- **Runtime:** Node.js / Bun
- **Database:** SQLite (better-sqlite3)
- **Orchestration:** n8n
- **AI Agent:** OpenCode with Alibaba quota
- **Browser:** Playwright (video recording, QA)
- **Templates:** Vite + React (planned)
- **Payments:** Stripe Checkout
- **Email:** SMTP/SES via n8n

## Development

### Commands

```bash
# Run Ralph AI orchestration
./ralph.sh

# Run Ralph once
./ralph.sh --once

# Run unit tests
cd lib && npm test

# Run E2E tests
cd lib && npx playwright test
```

### URLs

- Preview: `https://webpreview.ifrim.tech/{slug}`
- Live: `https://ifrim.tech/websites/{slug}`
- Video: `https://ifrim.tech/previews/videos/{slug}.mp4`

### Status Flow

```
pending → enriched → spec_ready → generating → preview_ready 
→ pitched → paid → publish_scheduled → published_live
```
