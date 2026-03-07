# PRD: Preview2Publish Automated Pipeline (Merged v3)

**Project:** ifrim.tech Lead Generation & Website Sales Automation  
**Owner:** Dani / ifrim.tech  
**Goal:** Scrape local businesses without websites, auto-generate preview sites + videos, pitch via cold email, collect payment via Stripe, publish automatically with quality gates and auditability.

---

## 1. Overview

### 1.1 Purpose

Fully automated pipeline running nightly on a Mac Mini that:

1. Scrapes local business leads via Apify
2. Generates a branded, non-hallucinated website preview
3. Creates a walkthrough video of the preview
4. Sends targeted email outreach
5. Collects payment via Stripe Checkout
6. Schedules publishing within 24 hours after quality verification

### 1.2 Goals

- Generate high-quality, factual business landing pages at scale
- Reduce marginal cost per site to near zero while maintaining quality gates
- Provide a clean conversion loop: preview link + video + pay to publish
- Maintain auditability, retries, and idempotency across all jobs
- Zero manual intervention from scraping to publication

### 1.3 Non-Goals (v1)

- Automated "own domain" connection and custom pricing tiers
- WhatsApp/Telegram outreach (email only for MVP)
- Full CMS/blog/ecommerce functionality
- Fully autonomous reply handling
- Multi-language sites

---

## 2. Users and Use Cases

### 2.1 Primary Users

- **Operator (you):** Monitors pipeline, handles exceptions, replies to interested leads
- **Local Businesses:** Target audience with weak or no website presence

### 2.2 Core User Stories

- As an operator, I want leads scraped and deduplicated so I don't send duplicates
- As an operator, I want each lead to produce a preview site and video so outreach is credible
- As a lead, I want to see a real preview quickly and understand the next step to publish
- As an operator, I want payment to schedule publishing within 24 hours and notify the buyer
- As an operator, I want full audit trails for compliance and debugging

---

## 3. System Architecture

### 3.1 Components

| Component | Tool | Where it runs | Purpose |
|-----------|------|---------------|---------|
| **Orchestrator** | n8n | Mac Mini | Workflow automation, job triggering |
| **AI Agent** | OpenCode (Alibaba quota) | Mac Mini | Site generation with quality controls |
| **Database** | SQLite | Mac Mini | Lead tracking, job state, audit logs |
| **Lead Scraping** | Apify (Google Maps actor) | Cloud | Lead ingestion and enrichment |
| **Video Recording** | Playwright + ffmpeg | Mac Mini | Walkthrough video creation |
| **Hosting** | Nginx | VPS (ifrim.tech) | Preview and live site hosting |
| **Payments** | Stripe Checkout | Cloud | Payment processing |
| **Email Outreach** | SMTP/SES via n8n | n8n | Cold outreach and confirmations |

### 3.2 Hosting Conventions

- **Preview URL:** `https://webpreview.ifrim.tech/{slug}`
- **Live URL:** `https://ifrim.tech/websites/{slug}`
- **Video URL:** `https://ifrim.tech/previews/videos/{slug}.mp4`

### 3.3 URL Standards

- All preview URLs must return `X-Robots-Tag: noindex, nofollow` header
- All preview pages must include visible "Preview" indicator
- Live sites must be fully indexable (no noindex headers)

---

## 4. Data Model

### 4.1 Tables

```sql
-- Leads table (core business data)
CREATE TABLE leads (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  business_name TEXT NOT NULL,
  category TEXT,
  address TEXT,
  city TEXT,
  email TEXT,
  phone TEXT,
  google_maps_url TEXT,
  slug TEXT UNIQUE NOT NULL,
  
  -- Pipeline state
  status TEXT DEFAULT 'pending',
  -- pending | enriched | spec_ready | generating | preview_ready 
  -- | pitched | paid | publish_scheduled | published_live | expired | blocked
  
  -- Source data for anti-hallucination
  gmb_url TEXT,
  reviews_json TEXT,
  photos_json TEXT,
  extracted_facts TEXT,
  
  -- Assets
  preview_url TEXT,
  live_url TEXT,
  video_path TEXT,
  video_url TEXT,
  
  -- Stripe
  stripe_session_id TEXT UNIQUE,
  stripe_payment_url TEXT,
  
  -- Deduplication
  dedupe_key TEXT UNIQUE,
  
  -- Tracking
  attempts INTEGER DEFAULT 0,
  error_log TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  pitched_at DATETIME,
  paid_at DATETIME,
  published_at DATETIME,
  expires_at DATETIME
);

-- Jobs table (idempotent job processing)
CREATE TABLE jobs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  lead_id INTEGER NOT NULL,
  job_type TEXT NOT NULL,
  -- enrich_lead | generate_spec | build_site | qa_site | deploy_preview 
  -- | render_video | send_email | record_payment | schedule_publish | publish_live
  
  status TEXT DEFAULT 'pending',
  -- pending | running | completed | failed | cancelled
  
  -- Scheduling
  run_at DATETIME,
  started_at DATETIME,
  completed_at DATETIME,
  
  -- Retry logic
  attempts INTEGER DEFAULT 0,
  max_attempts INTEGER DEFAULT 3,
  last_error TEXT,
  
  -- Concurrency control
  locked_by TEXT,
  locked_at DATETIME,
  
  -- Idempotency
  idempotency_key TEXT UNIQUE,
  
  -- Audit
  result_json TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  
  FOREIGN KEY (lead_id) REFERENCES leads(id)
);

-- Payments table (Stripe webhook deduplication)
CREATE TABLE payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  lead_id INTEGER NOT NULL,
  stripe_session_id TEXT UNIQUE NOT NULL,
  payment_status TEXT,
  amount INTEGER,
  currency TEXT,
  event_json TEXT,
  processed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  
  FOREIGN KEY (lead_id) REFERENCES leads(id)
);

-- Messages table (email tracking)
CREATE TABLE messages (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  lead_id INTEGER NOT NULL,
  channel TEXT DEFAULT 'email',
  message_type TEXT,
  -- outreach | confirmation | expiry_notice
  
  status TEXT DEFAULT 'pending',
  -- pending | sent | delivered | bounced | failed
  
  provider_id TEXT,
  payload_json TEXT,
  sent_at DATETIME,
  
  -- Prevent duplicate sends
  UNIQUE(lead_id, message_type),
  
  FOREIGN KEY (lead_id) REFERENCES leads(id)
);

-- Audit log (all state changes)
CREATE TABLE audit_log (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  lead_id INTEGER,
  job_id INTEGER,
  action TEXT NOT NULL,
  old_value TEXT,
  new_value TEXT,
  metadata TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

---

## 5. Pipeline Workflow

### 5.1 Lead Lifecycle

```
pending → enriched → spec_ready → generating → preview_ready 
→ pitched → paid → publish_scheduled → published_live

Alternative paths:
- pending → blocked (after 3 failed attempts)
- pitched → expired (after 30 days unpaid)
```

### 5.2 End-to-End Flow (Nightly)

**NIGHT (Automated)**

1. **Lead Ingestion**
   - Trigger: Scheduled n8n workflow (e.g., 10:00 PM)
   - Action: Apify Google Maps Scraper → SQLite
   - Filter: Businesses with no website, target categories/cities
   - Deduplication: Skip if `dedupe_key` exists

2. **Spec Generation** (OpenCode)
   - Trigger: Job runner picks up `pending` leads
   - Action: Generate structured spec from extracted facts
   - Anti-hallucination: Use only Apify data, reviews, photos
   - Output: JSON spec file for site generation

3. **Site Generation** (OpenCode)
   - Trigger: `generate_spec` job completion
   - Action: Build static site from template + spec
   - Templates: 3 base designs (salon, barber, home service)
   - Output: Complete `index.html` with embedded CSS
   - Quality gates enforced during generation

4. **QA Site** (Ralph Loop)
   - Trigger: `build_site` job completion
   - Action: Automated quality checks (see Section 6)
   - Retry: Up to 3 iterations if QA fails
   - Output: `qa_result_json` stored in DB

5. **Deploy Preview**
   - Trigger: `qa_site` passes
   - Action: rsync to VPS `/var/www/ifrim.tech/preview/{slug}/`
   - Validation: HTTP 200 check
   - Headers: Inject `X-Robots-Tag: noindex, nofollow`
   - Update: `preview_url`, `status = preview_ready`

6. **Render Video**
   - Trigger: Preview deployment confirmed
   - Action: Playwright + ffmpeg screen recording
   - Input: Preview URL
   - Output: 30-45s MP4 → `/tmp/pipeline/videos/{slug}.mp4`
   - Upload: rsync to VPS `/var/www/ifrim.tech/previews/videos/`
   - Update: `video_url`, create `send_email` job

7. **Create Stripe Payment**
   - Trigger: Video ready
   - Action: Create Checkout Session
   - Metadata: `lead_id`, `slug`, `preview_url`
   - Amount: $300 USD
   - Update: `stripe_session_id`, `stripe_payment_url`
   - Inject: Replace placeholder in preview HTML with real payment URL

8. **Send Outreach Email**
   - Trigger: Payment link ready
   - Action: Send via SMTP/SES
   - Rate limit: Max 50-100/day initially
   - Prevent duplicates: UNIQUE constraint on `(lead_id, 'outreach')`
   - Update: `status = pitched`, `pitched_at = now()`
   - Set: `expires_at = now() + 30 days`

**ANYTIME (Real-time via Webhook)**

9. **Stripe Webhook Handler**
   - Endpoint: `https://ifrim.tech/webhooks/stripe`
   - Event: `checkout.session.completed`
   - Verification: Stripe signature validation
   - Idempotency: Check `payments` table by `stripe_session_id`
   - Actions:
     1. Insert into `payments` table
     2. Update lead: `status = paid`, `paid_at = now()`
     3. Create `publish_live` job with `run_at = next_publish_window()`
     4. Update lead: `status = publish_scheduled`

10. **Publish Live** (Scheduled Job)
    - Trigger: `run_at` time reached (within 24h of payment)
    - Strategy: Publish at next fixed window (10:00 or 18:00 CET)
    - Actions:
      1. SSH to VPS: Copy `/preview/{slug}/` → `/websites/{slug}/`
      2. Remove watermark: Delete `.watermark-overlay` div
      3. Remove noindex headers for live location
      4. Validate live URL returns 200
      5. Update lead: `status = published_live`, `published_at = now()`
      6. Send confirmation email with live URL
      7. Log audit trail

### 5.3 Preview Expiration

- **Auto-expiry:** 30 days after `pitched_at` if `status != paid`
- **Expiry job:** Daily cleanup task
- **Actions on expiry:**
  1. Delete preview files from VPS
  2. Delete video files from VPS
  3. Update lead: `status = expired`
  4. Optional: Send expiry notice email
  5. Keep minimal audit records for compliance

---

## 6. Quality Control (Ralph Loop)

### 6.1 Scope

Ralph Loop applies to:
- `generate_spec` - Ensuring factual accuracy
- `build_site` - Ensuring completeness
- `qa_site` - Pass/fail validation

Must NOT loop over messaging or publishing.

### 6.2 Anti-Hallucination Rules (Hard Constraints)

**Allowed sources only:**
- Apify extracted facts
- Business reviews text (verbatim quotes only)
- Business category templates
- Google Business photos

**Strictly prohibited:**
- Invented years in business
- Invented awards, claims, guarantees
- Invented service coverage areas
- Invented customer testimonials
- Generic placeholder text

### 6.3 QA Gates (Pass/Fail)

A preview build passes ONLY if ALL of the following are true:

- [ ] Required sections exist: Hero, Services, Reviews, Hours, Contact, Map
- [ ] Phone number appears above the fold
- [ ] Primary CTA button appears above the fold
- [ ] Address is present and accurate
- [ ] Reviews displayed only as quotes from source text (not invented)
- [ ] No broken internal links
- [ ] No `[INSERT]` or `[PLACEHOLDER]` text remains
- [ ] Business name appears in H1 and page title
- [ ] Mobile responsive (verified via Playwright viewport test)
- [ ] Watermark overlay is present and visible
- [ ] Preview response sends `X-Robots-Tag: noindex, nofollow`
- [ ] Stripe CTA button present with correct payment URL

### 6.4 Retry Policy

- Max 3 attempts per `build_site` job
- On failure: Log error, increment `attempts`, requeue with backoff
- After 3 failures: Mark lead as `blocked`, alert operator

---

## 7. Content and Assets

### 7.1 Images

**Source:** Google Business photos from Apify

**Requirements:**
- Download and cache per lead in `/tmp/pipeline/assets/{slug}/`
- Limit: 6-12 photos maximum
- Optimization: Resize to web-appropriate dimensions
- Fallback: If no photos available, use layout without hero image

### 7.2 Video

**Input:** Preview URL

**Requirements:**
- Format: MP4 (H.264)
- Duration: 30-45 seconds
- Recording: Playwright scroll simulation
- Shots: Hero → Services → Reviews → Contact
- Hosting: VPS at `ifrim.tech/previews/videos/{slug}.mp4`
- Success criteria: File exists, duration > 20s, under 10MB

### 7.3 Artifact Management

**See:** `docs/artifact-management-strategy.md` for complete details

**Summary:**
- **Specs:** Store structured JSON in SQLite, generate markdown on-demand
- **Source Code:** Shared templates + optional per-site customization layers
- **Retention:** Keep intermediate artifacts for 90 days, then auto-delete
- **Version Control:** Git everything (specs + built HTML + customizations)
- **Storage:** ~565 KB per site (without images in git)

---

## 8. Stripe Integration

### 8.1 Checkout Session

```javascript
const session = await stripe.checkout.sessions.create({
  payment_method_types: ['card'],
  line_items: [{
    price_data: {
      currency: 'usd',
      product_data: { 
        name: `Website for ${businessName}`,
        description: `Professional website for ${businessName} - includes 1 year hosting`
      },
      unit_amount: 30000, // $300.00
    },
    quantity: 1,
  }],
  mode: 'payment',
  success_url: `https://ifrim.tech/websites/${slug}?paid=true`,
  cancel_url: `https://webpreview.ifrim.tech/${slug}`,
  metadata: { 
    lead_id: leadId,
    slug: slug, 
    email: email, 
    business_name: businessName 
  }
});
```

### 8.2 Webhook Handling

**Endpoint:** `POST /webhooks/stripe`

**Security:**
- Verify Stripe signature using webhook secret
- Reject requests without valid signature

**Idempotency:**
- Check `payments` table for existing `stripe_session_id`
- If found: Return 200 (already processed)
- If not found: Process and insert

**Processing:**
1. Parse event, extract `checkout.session.completed`
2. Extract metadata: `lead_id`, `slug`, `email`
3. Insert payment record
4. Update lead status to `paid`
5. Create `publish_live` job with scheduled time
6. Return 200 to Stripe

### 8.3 Publish Scheduling

- **Default:** Schedule within 24 hours of payment
- **Strategy:** Next fixed window (10:00 or 18:00 CET)
- **Example:** Payment at 14:30 → Publish at 18:00 same day
- **Example:** Payment at 22:00 → Publish at 10:00 next day

---

## 9. Email Outreach

### 9.1 Sender Identity

**From:** Dedicated outreach domain (e.g., `sites@getifrim.com`)
**Reply-To:** `contact@ifrim.tech`

**Deliverability Requirements:**
- Separate sending domain (not ifrim.tech directly)
- SPF, DKIM, DMARC configured
- Domain warm-up: Start with 10-20 emails/day, ramp to 50-100/day
- Monitor bounce rates (< 5%) and spam complaints (< 0.1%)

### 9.2 Email Content

**Subject:** I built a preview website for {business_name}

**Body:**
```
Hi [Business Name] Team,

I came across {business_name} and noticed you don't have a website yet. 
I specialize in helping local businesses establish their online presence.

I took the liberty of creating a preview website for you:

👉 View your website preview: {preview_url}
🎬 Watch the walkthrough: {video_url}

The preview includes:
- Professional design tailored to {category} businesses
- Mobile-responsive layout
- Your business information and location
- Sample of how customer reviews would look

If you like what you see, you can unlock the full website for $300 (one-time fee).
This includes hosting for the first year and a live site within 24 hours of payment.

👉 Unlock your website: {stripe_payment_url}

Questions? Just reply to this email.

Best,
Dani
ifrim.tech

---
If you don't want to receive these preview offers, reply with "unsubscribe" 
and I'll remove you from my list.
```

### 9.3 Safety Controls

- **Daily caps:** Configurable (default: 50/day initially)
- **Duplicate prevention:** UNIQUE constraint on `(lead_id, 'outreach')`
- **Bounce tracking:** Update `messages.status = 'bounced'` if provider reports
- **Unsubscribe handling:** Manual via replies (automated in v2)

---

## 10. Operational Requirements

### 10.1 Job Runner (Mac Mini)

**Polling:**
- Interval: 30 seconds (configurable)
- Query: `SELECT * FROM jobs WHERE status = 'pending' AND run_at <= NOW() ORDER BY run_at`

**Concurrency Control:**
- Row-level locking via `locked_by` and `locked_at`
- Lock timeout: 5 minutes
- Cleanup: Reset locks older than 10 minutes

**Retry Logic:**
- Exponential backoff: 5min, 15min, 45min
- Max attempts: Configurable per job type (default: 3)
- Failed jobs: Alert operator after max attempts

**Job Types & Timeouts:**
- `enrich_lead`: 2 minutes
- `generate_spec`: 5 minutes
- `build_site`: 10 minutes
- `qa_site`: 5 minutes
- `deploy_preview`: 2 minutes
- `render_video`: 5 minutes
- `send_email`: 1 minute
- `record_payment`: 1 minute
- `schedule_publish`: 1 minute
- `publish_live`: 3 minutes

### 10.2 Observability

**Dashboard Queries:**
```sql
-- Leads by status
SELECT status, COUNT(*) FROM leads GROUP BY status;

-- Conversion funnel
SELECT 
  COUNT(*) as total_leads,
  COUNT(CASE WHEN status IN ('pitched', 'paid', 'published_live') THEN 1 END) as pitched,
  COUNT(CASE WHEN status IN ('paid', 'published_live') THEN 1 END) as paid,
  COUNT(CASE WHEN status = 'published_live' THEN 1 END) as published
FROM leads;

-- Failed jobs
SELECT job_type, COUNT(*) FROM jobs WHERE status = 'failed' GROUP BY job_type;

-- Emails sent today
SELECT COUNT(*) FROM messages WHERE DATE(sent_at) = DATE('now');
```

**Per-Lead Audit Trail:**
- All job executions logged in `audit_log` table
- Error details stored in `jobs.last_error`
- Console output captured per job (optional)

### 10.3 Security

**VPS:**
- Firewall: Only 80, 443, 22 open
- SSH: Key-based auth only, no root login
- Stripe webhook secret: Environment variable only
- Database: Local SQLite (no network exposure)

**Mac Mini:**
- SSH deploy keys with restricted permissions (rsync only)
- Apify API key: Environment variable
- OpenCode/Alibaba credentials: Secure storage
- Job runner: Run as unprivileged user

**Data Protection:**
- No PII stored longer than necessary
- Expired leads purged after 90 days
- Payment data: Stripe handles (PCI compliance)

---

## 11. VPS Configuration

### 11.1 Nginx Config

```nginx
# Preview sites (noindex)
location /preview/ {
    alias /var/www/ifrim.tech/preview/;
    autoindex off;
    add_header X-Robots-Tag "noindex, nofollow" always;
}

# Live sites (indexable)
location /websites/ {
    alias /var/www/ifrim.tech/websites/;
    autoindex off;
}

# Video files
location /previews/videos/ {
    alias /var/www/ifrim.tech/previews/videos/;
    autoindex off;
    add_header X-Robots-Tag "noindex, nofollow" always;
    
    # Enable video streaming
    location ~* \.mp4$ {
        add_header Accept-Ranges bytes;
        add_header Cache-Control "public, max-age=86400";
    }
}

# Stripe webhook endpoint
location /webhooks/stripe {
    proxy_pass http://localhost:3000/webhooks/stripe;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
}
```

### 11.2 Directory Structure

```
/var/www/ifrim.tech/
├── preview/           # Watermarked preview sites
│   └── {slug}/
│       └── index.html
├── websites/          # Live published sites
│   └── {slug}/
│       └── index.html
└── previews/
    └── videos/        # Walkthrough videos
        └── {slug}.mp4
```

---

## 12. Success Metrics (v1)

**Pipeline Health:**
- [ ] Pipeline runs overnight with zero manual input
- [ ] At least 20 leads processed per night
- [ ] Preview site live within 15 minutes of processing start per lead
- [ ] Zero duplicate emails sent
- [ ] Zero duplicate payment processing

**Quality Gates:**
- [ ] 100% of preview sites pass QA checklist
- [ ] 0% hallucinated claims in published sites
- [ ] 100% of live sites have watermark removed
- [ ] 100% of preview sites have noindex headers

**Business Metrics:**
- [ ] Stripe → site unlock under 2 minutes after scheduled window
- [ ] At least 1 paying client in first 2 weeks of running
- [ ] Email delivery rate > 95%
- [ ] Bounce rate < 5%

---

## 13. Open Questions (TBD)

| # | Question | Options | Decision |
|---|----------|---------|----------|
| 1 | Email sourcing | Scrape business site / Hunter.io / skip no-email leads | **TBD** |
| 2 | Outreach domain | New domain vs subdomain | **TBD** |
| 3 | Video hosting | VPS direct / Cloudflare R2 | **VPS for v1** |
| 4 | Batch size | Depends on Alibaba quota testing | **Test first** |
| 5 | Template variations | 3 templates vs more | **3 for v1** |

---

## 14. Acceptance Criteria (v1)

A lead is considered successfully processed when:

- [ ] Preview accessible at `webpreview.ifrim.tech/{slug}`
- [ ] Preview has visible preview marker and `X-Robots-Tag: noindex`
- [ ] Video exists and linked in outreach email
- [ ] Outreach email sent exactly once per lead
- [ ] Payment via Stripe creates exactly one scheduled publish job
- [ ] Publish job runs within 24h and:
  - [ ] Removes preview watermark
  - [ ] Copies to live location
  - [ ] Sends confirmation email with live URL
- [ ] If unpaid after 30 days, preview removed and lead marked `expired`
- [ ] All state changes logged in audit trail
- [ ] No hallucinated claims in any published content

---

## 15. Implementation Phases

### Phase 1: Foundation (Week 1)
- [ ] Set up SQLite schema
- [ ] Configure VPS with Nginx
- [ ] Set up Stripe webhook endpoint
- [ ] Configure n8n on Mac Mini
- [ ] Test Apify → SQLite ingestion

### Phase 2: Site Generation (Week 2)
- [ ] Build 3 base templates
- [ ] Implement OpenCode integration
- [ ] Build QA checklist validation
- [ ] Test preview deployment

### Phase 3: Video & Outreach (Week 3)
- [ ] Build Playwright video recorder
- [ ] Set up email provider
- [ ] Configure outreach domain
- [ ] Test full pipeline end-to-end

### Phase 4: Payment & Publish (Week 4)
- [ ] Integrate Stripe Checkout
- [ ] Build webhook handler
- [ ] Implement publish workflow
- [ ] Test payment → live flow

### Phase 5: Polish & Launch (Week 5)
- [ ] Add monitoring dashboard
- [ ] Configure daily send limits
- [ ] Warm up email domain
- [ ] Launch with small batch

---

*This PRD resolves conflicts between PRD-1 (system design) and PRD-2 (implementation runbook), maintaining PRD-1's quality controls and auditability while adopting PRD-2's practical n8n-based execution approach.*
