# Artifact Management Strategy

## Overview

This document defines how we manage all generated artifacts (specs, source code, built sites) throughout the pipeline lifecycle.

---

## Storage Strategy

### 1. Specification Storage

**Approach:** Database + Generated Markdown

**Implementation:**
- Store structured data in SQLite `leads` table:
  - `extracted_facts` (JSON TEXT field)
  - `reviews_json` (JSON TEXT field)
  - `photos_json` (JSON TEXT field)
  - `spec_json` (JSON TEXT field - structured spec data)

- Generate markdown on-demand when needed:
  - For human review during QA
  - For debugging failed builds
  - For manual edits before generation

**Why this approach:**
- Structured data in DB is queryable (SELECT WHERE category = 'salon')
- No file management overhead for thousands of leads
- Can regenerate markdown anytime from DB data
- Easy to track changes in audit_log table

**Example database query:**
```sql
SELECT 
  business_name,
  json_extract(spec_json, '$.hero.headline') as headline,
  json_extract(spec_json, '$.services') as services
FROM leads
WHERE id = 123;
```

---

### 2. Source Code Management

**Approach:** Templates + Customization Layers

**Current V1 focus:** salon/barber templates first. Home-service templates can be added later.

**Directory Structure:**
```
src/
├── templates/
│   ├── SalonTemplate.jsx           # Base salon template
│   ├── BarberTemplate.jsx          # Base barber template
│   └── HomeServiceTemplate.jsx     # Future home-service template
│
├── customizations/                  # Per-site overrides
│   └── {slug}/
│       ├── custom-styles.css       # CSS overrides
│       ├── custom-header.jsx       # Header component override
│       └── custom-sections.json    # Section configuration
│
└── build.js                        # Build script
```

**How it works:**

1. **Base Templates:** shared React components for each category
   - salons use `SalonTemplate.jsx`
   - barbers use `BarberTemplate.jsx`
   - future home-service businesses use `HomeServiceTemplate.jsx`

2. **Customization Layer:** Optional per-site overrides
   - If `src/customizations/{slug}/custom-styles.css` exists, apply it
   - If `src/customizations/{slug}/custom-header.jsx` exists, use it instead of default
   - If no customizations exist, use base template as-is

3. **Build Process:**
   ```bash
    # For Splash Salon (no customizations)
    node src/build.js --slug splash-salon --template salon

   # For a site with customizations
    node src/build.js --slug some-business --template salon --custom-dir src/customizations/some-business
   ```

**Why this approach:**
- Less code duplication than separate projects per site
- More flexibility than pure templates
- Can customize specific businesses without forking entire codebase
- Base template improvements benefit all sites using that template

---

### 3. Retention Policy

**Approach:** Keep intermediate artifacts for 90 days, then auto-delete

**Lifecycle:**

| Stage | What Exists | Location | Retention |
|-------|-------------|----------|-----------|
| **Lead Created** | DB record + scraped data | SQLite | Forever |
| **Spec Generated** | spec_json in DB | SQLite | Forever |
| **Site Built** | Generated HTML | VPS + Git | Forever (live) / 90 days (intermediate) |
| **Site Published** | Live HTML on VPS | VPS | Forever |
| **90 Days After Publish** | Auto-delete build artifacts | Git | Keep final version only |

**What gets deleted after 90 days:**
- `src/customizations/{slug}/` directories (if any customizations were created)
- Intermediate build files in `dist/` directory
- Old versions of generated HTML in git (keep only the live version)

**What stays forever:**
- Database records (leads, specs, audit logs)
- Final published HTML on VPS
- Current version in git repository

**Cleanup job (runs daily):**
```sql
-- Find sites published > 90 days ago
SELECT slug FROM leads 
WHERE status = 'published_live' 
  AND published_at < datetime('now', '-90 days')
  AND cleanup_at IS NULL;

-- For each slug, delete:
-- 1. src/customizations/{slug}/
-- 2. dist/{slug}/ intermediate builds
-- 3. Mark cleanup_at = now()
```

---

### 4. Version Control Strategy

**Approach:** Git everything (specs + built HTML)

**Repository Structure:**
```
preview2publish/
├── .gitignore                      # Ignore node_modules, .env, etc.
│
├── src/                            # Pipeline code (git tracked)
│   ├── templates/
│   ├── customizations/             # Git tracked
│   └── build.js
│
├── specs/                          # Generated specs (git tracked)
│   ├── splash-salon.md
│   ├── jagged-edge-hair-salon.md
│   └── ...
│
├── dist/                           # Built HTML (git tracked)
│   ├── splash-salon/
│   │   ├── index.html
│   │   └── images/
│   ├── dubs-place/
│   │   ├── index.html
│   │   └── images/
│   └── ...
│
├── .agent/                         # Agent files (git tracked)
├── docs/                           # Documentation (git tracked)
└── database/                       # SQLite DB (git ignored - too large)
    └── pipeline.db
```

**Git workflow:**

1. **After spec generation:**
   ```bash
   git add specs/splash-salon.md
   git commit -m "Add spec for Splash Salon"
   ```

2. **After site build:**
   ```bash
   git add dist/splash-salon/
   git commit -m "Build preview site for Splash Salon"
   ```

3. **After publishing:**
   ```bash
   git add dist/splash-salon/
   git commit -m "Publish live: Splash Salon - remove watermark"
   ```

**Branch strategy:**
- `main` - Production-ready sites only
- No branches per site - all commits go to main
- Each commit = one site action (spec, build, publish)

**Why git everything:**
- Complete audit trail of every version
- Can rollback to any previous version
- Can diff versions to see what changed
- Can rebuild any site from git history
- Can track when customizations were added/removed

**Trade-offs:**
- Repository will grow large over time (thousands of HTML files)
- Git operations may slow down
- Solution: Archive old sites to separate repo after 1 year

---

## Complete File Lifecycle

### Example: Splash Salon

**Day 0: Lead Scraped**
```
SQLite: leads table row created
       extracted_facts = {...}
       reviews_json = {...}
       photos_json = {...}
```

**Day 0: Spec Generated**
```
SQLite: leads.spec_json = {...}
Git:    specs/splash-salon.md committed
        "Add spec for Splash Salon"
```

**Day 0: Site Built (with customizations)**
```
Local:  src/customizations/splash-salon/custom-styles.css
        dist/splash-salon/index.html
        dist/splash-salon/images/*.jpg
        
Git:    src/customizations/splash-salon/ committed
        dist/splash-salon/ committed
        "Build preview: Splash Salon with custom styles"
```

**Day 0: Deployed to Preview**
```
VPS:    /var/www/ifrim.tech/preview/splash-salon/index.html
        /var/www/ifrim.tech/preview/splash-salon/images/*.jpg

SQLite: leads.preview_url = "https://webpreview.ifrim.tech/splash-salon"
        leads.status = "preview_ready"
```

**Day 1: Payment Received**
```
SQLite: leads.status = "paid"
        leads.paid_at = timestamp

VPS:    Copy /preview/ → /websites/
        Remove watermark div

Git:    dist/splash-salon/index.html committed
        "Publish live: Splash Salon - payment received"

SQLite: leads.status = "published_live"
        leads.live_url = "https://ifrim.tech/websites/splash-salon"
```

**Day 91: Auto-cleanup**
```
Local:  Delete src/customizations/splash-salon/
        (Kept in git history for 90 days)

SQLite: leads.cleanup_at = timestamp
```

**Forever:**
```
SQLite: All database records remain
VPS:    Live site remains at /websites/splash-salon/
Git:     Final version remains in main branch
         Old versions in git history (can be archived after 1 year)
```

---

## Storage Estimates

**Per site:**
- Spec markdown: ~10 KB
- Customizations: ~5 KB (if any)
- Built HTML: ~50 KB
- Images: ~500 KB (5-6 optimized photos)
- **Total: ~565 KB per site**

**After 1000 sites:**
- Git repo size: ~565 MB (without images in git)
- VPS storage: ~565 MB (with images)
- SQLite database: ~50 MB

**After 1 year (3650 sites):**
- Git repo size: ~2 GB
- VPS storage: ~2 GB
- SQLite database: ~180 MB

**Mitigation:**
- Don't commit images to git (only on VPS)
- Archive old sites to cold storage after 1 year
- Compress git history with `git gc`

---

## Backup Strategy

### What to Backup

1. **SQLite Database** (daily)
   - All structured data
   - Audit logs
   - Payment records

2. **Git Repository** (continuous)
   - Specs and built HTML
   - Customizations
   - Pipeline code

3. **VPS Live Sites** (daily)
   - Published websites
   - Images

### Backup Commands

```bash
# Daily database backup
sqlite3 database/pipeline.db ".backup 'backups/pipeline-$(date +%Y%m%d).db'"

# Git remote backup (automatic with git push)
git push origin main

# VPS backup (rsync to backup server)
rsync -avz user@vps:/var/www/ifrim.tech/websites/ backups/vps-websites/
```

---

## Recovery Procedures

### Recover Lost Spec

```bash
# From git history
git log --all --full-history -- specs/splash-salon.md
git checkout <commit-hash> -- specs/splash-salon.md

# From database
sqlite3 database/pipeline.db "SELECT spec_json FROM leads WHERE slug = 'splash-salon'"
# Then regenerate markdown from JSON
```

### Recover Lost Site

```bash
# From git
git checkout main -- dist/splash-salon/

# Rebuild from spec
node src/build.js --slug splash-salon --template salon
```

### Recover After VPS Failure

```bash
# Restore from git + database
# 1. Rebuild all published sites
for slug in $(sqlite3 database/pipeline.db "SELECT slug FROM leads WHERE status = 'published_live'"); do
  node src/build.js --slug $slug --template $(get_template_for_slug $slug)
  rsync -avz dist/$slug/ user@vps:/var/www/ifrim.tech/websites/$slug/
done
```

---

## Implementation Checklist

- [ ] Add `spec_json` TEXT field to `leads` table
- [ ] Create `src/customizations/` directory structure
- [ ] Update build script to support customization layers
- [ ] Create daily cleanup job (delete artifacts > 90 days)
- [ ] Add `.gitignore` rules for database and temp files
- [ ] Set up backup cron jobs
- [ ] Test recovery procedures
- [ ] Document in AGENTS.md

---

## Questions?

- **Why not use S3/cloud storage?** Overkill for this scale. Git + VPS is simpler and cheaper.
- **Why 90 days?** Balance of audit trail and storage. Can adjust based on actual usage.
- **What if we need to rebuild a site after 90 days?** Re-scrape from Google Maps or restore from git history.
- **What about images?** Don't commit to git (too large). Keep on VPS only. Can re-download from Google Maps if needed.

---

## Summary

| Artifact | Primary Storage | Backup | Retention | Version Control |
|----------|----------------|--------|-----------|-----------------|
| Structured spec data | SQLite | Daily backup | Forever | Via DB backup |
| Markdown spec | Generated on-demand | Git | Forever | Git (committed) |
| Customizations | Local filesystem | Git | 90 days after publish | Git (committed) |
| Built HTML | VPS + Git | VPS backup + Git | Forever (live) / 90 days (intermediate) | Git (committed) |
| Images | VPS only | VPS backup | Forever | None (re-download if needed) |
| Database | SQLite | Daily backup | Forever | Via DB backup |
