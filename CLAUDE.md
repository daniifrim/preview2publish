# Preview2Publish - Claude Code Context

**Project:** Automated website sales pipeline for local businesses  
**Status:** Foundation phase (0% implemented)  
**Stack:** SQLite, n8n, Playwright, Stripe, Apify

## Quick Start

```bash
# Run Ralph AI agent loop
./ralph.sh

# Run unit tests
cd lib && npm test

# Run E2E tests
cd lib && npx playwright test
```

## Key Documents

| Document | Purpose |
|----------|---------|
| `@AGENTS.md` | Full project documentation and standards |
| `REQUIREMENTS.md` | Complete PRD (753 lines) with database schema |
| `.agent/prd/PRD.md` | Product requirements and features |

## Current State

**Implemented:** Ralph TUI orchestration, testing config, agent skills  
**Not Implemented:** Database, pipeline, templates, integrations, source code

## Implementation Priority

1. Create `src/` directory structure
2. Set up SQLite database with schema from PRD
3. Implement lead ingestion (Apify integration)
4. Build site generation pipeline
5. Add video rendering, email, Stripe

## Code Standards

- Files: 200-300 lines max
- Test everything (Vitest + Playwright)
- Anti-hallucination: Apify facts only
- Reuse before creating
- Conventional commits

## Architecture

```
Mac Mini: n8n → SQLite → OpenCode → Playwright
   ↓ rsync
VPS: Nginx → /preview/ → /websites/
   ↑
Apify → Stripe → SMTP
```

See `@AGENTS.md` for full documentation.