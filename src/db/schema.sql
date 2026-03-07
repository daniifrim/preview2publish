-- Preview2Publish Database Schema
-- ABOUTME: SQLite schema for lead tracking, job processing, and audit logging

-- Leads table (core business data)
CREATE TABLE IF NOT EXISTS leads (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  business_name TEXT NOT NULL,
  category TEXT,
  vertical TEXT,
  address TEXT,
  city TEXT,
  state TEXT,
  postal_code TEXT,
  phone TEXT,
  phone_formatted TEXT,
  email TEXT,
  google_maps_url TEXT,
  slug TEXT UNIQUE NOT NULL,
  
  status TEXT DEFAULT 'pending',
  
  extracted_facts TEXT,
  reviews_json TEXT,
  photos_json TEXT,
  spec_json TEXT,
  
  facebook_url TEXT,
  facebook_validated INTEGER DEFAULT 0,
  instagram_url TEXT,
  instagram_username TEXT,
  instagram_validated INTEGER DEFAULT 0,
  primary_channel TEXT,
  
  is_multi_location INTEGER DEFAULT 0,
  multi_location_confidence TEXT,
  
  v1_qualified INTEGER DEFAULT 0,
  qualification_status TEXT,
  qualification_notes TEXT,
  
  preview_url TEXT,
  live_url TEXT,
  video_path TEXT,
  video_url TEXT,
  
  stripe_session_id TEXT UNIQUE,
  stripe_payment_url TEXT,
  
  dedupe_key TEXT UNIQUE,
  
  attempts INTEGER DEFAULT 0,
  error_log TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  pitched_at DATETIME,
  paid_at DATETIME,
  published_at DATETIME,
  expires_at DATETIME
);

-- Jobs table (idempotent job processing)
CREATE TABLE IF NOT EXISTS jobs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  lead_id INTEGER NOT NULL,
  job_type TEXT NOT NULL,
  
  status TEXT DEFAULT 'pending',
  
  run_at DATETIME,
  started_at DATETIME,
  completed_at DATETIME,
  
  attempts INTEGER DEFAULT 0,
  max_attempts INTEGER DEFAULT 3,
  last_error TEXT,
  
  locked_by TEXT,
  locked_at DATETIME,
  
  idempotency_key TEXT UNIQUE,
  
  result_json TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  
  FOREIGN KEY (lead_id) REFERENCES leads(id)
);

-- Payments table (Stripe webhook deduplication)
CREATE TABLE IF NOT EXISTS payments (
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
CREATE TABLE IF NOT EXISTS messages (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  lead_id INTEGER NOT NULL,
  channel TEXT DEFAULT 'email',
  message_type TEXT,
  status TEXT DEFAULT 'pending',
  provider_id TEXT,
  payload_json TEXT,
  sent_at DATETIME,
  
  UNIQUE(lead_id, message_type),
  
  FOREIGN KEY (lead_id) REFERENCES leads(id)
);

-- Audit log (all state changes)
CREATE TABLE IF NOT EXISTS audit_log (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  lead_id INTEGER,
  job_id INTEGER,
  action TEXT NOT NULL,
  old_value TEXT,
  new_value TEXT,
  metadata TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_leads_status ON leads(status);
CREATE INDEX IF NOT EXISTS idx_leads_v1_qualified ON leads(v1_qualified);
CREATE INDEX IF NOT EXISTS idx_leads_slug ON leads(slug);
CREATE INDEX IF NOT EXISTS idx_jobs_status ON jobs(status);
CREATE INDEX IF NOT EXISTS idx_jobs_lead_id ON jobs(lead_id);
CREATE INDEX IF NOT EXISTS idx_jobs_job_type ON jobs(job_type);
CREATE INDEX IF NOT EXISTS idx_audit_lead_id ON audit_log(lead_id);
