-- ================================================================
-- Iskolar.ai — Initial Database Schema
-- Version: 1.0.0
-- Database: PostgreSQL 16 + TimescaleDB
-- ================================================================

-- ================================================================
-- EXTENSIONS
-- ================================================================
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";          -- Fuzzy text search
CREATE EXTENSION IF NOT EXISTS "timescaledb";       -- Time-series

-- ================================================================
-- ENUMS
-- ================================================================
CREATE TYPE user_role AS ENUM ('student', 'teacher', 'parent', 'admin', 'superadmin');
CREATE TYPE subscription_tier AS ENUM ('free', 'basic', 'premium', 'school', 'enterprise');
CREATE TYPE payment_status AS ENUM ('pending', 'completed', 'failed', 'refunded', 'expired');
CREATE TYPE file_type AS ENUM ('document', 'image', 'video', 'audio', 'archive', 'other');
CREATE TYPE project_status AS ENUM ('active', 'completed', 'archived', 'paused');
CREATE TYPE subject_code AS ENUM (
    'math', 'science', 'english', 'filipino',
    'araling_panlipunan', 'tle', 'mapeh',
    'esp', 'mother_tongue', 'general'
);

-- ================================================================
-- USERS & AUTHENTICATION
-- ================================================================
CREATE TABLE users (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email           VARCHAR(255) UNIQUE,
    phone           VARCHAR(20) UNIQUE,         -- PH mobile (+63...)
    password_hash   TEXT NOT NULL,
    role            user_role NOT NULL DEFAULT 'student',

    -- Profile
    first_name      VARCHAR(100) NOT NULL,
    last_name       VARCHAR(100) NOT NULL,
    display_name    VARCHAR(100),
    avatar_url      TEXT,
    grade_level     SMALLINT CHECK (grade_level BETWEEN 1 AND 12),
    school_name     VARCHAR(255),
    region          VARCHAR(100),               -- e.g., "NCR", "Region VII"
    language_pref   VARCHAR(10) DEFAULT 'tl',   -- 'tl' (Filipino), 'en', 'ceb', etc.

    -- Subscription
    subscription    subscription_tier NOT NULL DEFAULT 'free',
    subscription_expires_at TIMESTAMPTZ,

    -- Security
    email_verified  BOOLEAN DEFAULT FALSE,
    phone_verified  BOOLEAN DEFAULT FALSE,
    mfa_enabled     BOOLEAN DEFAULT FALSE,
    mfa_secret      TEXT,                       -- TOTP secret (encrypted)
    failed_logins   SMALLINT DEFAULT 0,
    locked_until    TIMESTAMPTZ,
    last_login_at   TIMESTAMPTZ,
    last_login_ip   INET,

    -- Parental controls (for minors)
    parent_id       UUID REFERENCES users(id),
    parental_consent BOOLEAN DEFAULT FALSE,
    birth_date      DATE,

    -- Metadata
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at      TIMESTAMPTZ                 -- Soft delete
);

CREATE INDEX idx_users_email ON users(email) WHERE deleted_at IS NULL;
CREATE INDEX idx_users_phone ON users(phone) WHERE deleted_at IS NULL;
CREATE INDEX idx_users_role ON users(role);
CREATE INDEX idx_users_parent ON users(parent_id);
CREATE INDEX idx_users_subscription ON users(subscription);

-- ================================================================
-- SESSIONS & REFRESH TOKENS
-- ================================================================
CREATE TABLE sessions (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash      TEXT NOT NULL UNIQUE,        -- SHA256 of refresh token
    device_info     JSONB,                       -- { browser, os, device }
    ip_address      INET,
    expires_at      TIMESTAMPTZ NOT NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    revoked_at      TIMESTAMPTZ
);

CREATE INDEX idx_sessions_user ON sessions(user_id) WHERE revoked_at IS NULL;
CREATE INDEX idx_sessions_expires ON sessions(expires_at);

-- ================================================================
-- SUBJECTS
-- ================================================================
CREATE TABLE subjects (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code            subject_code NOT NULL,
    name            VARCHAR(100) NOT NULL,       -- "Mathematics"
    name_fil        VARCHAR(100),                -- "Matematika"
    description     TEXT,
    grade_level     SMALLINT NOT NULL CHECK (grade_level BETWEEN 1 AND 12),
    quarter         SMALLINT CHECK (quarter BETWEEN 1 AND 4),
    curriculum_ref  VARCHAR(100),                -- DepEd curriculum code
    icon_url        TEXT,
    color_hex       VARCHAR(7),                  -- "#3B82F6"

    -- Content
    topics          JSONB DEFAULT '[]',          -- [{id, title, order, subtopics: [...]}]
    learning_competencies JSONB DEFAULT '[]',    -- DepEd learning competencies

    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE(code, grade_level, quarter)
);

CREATE INDEX idx_subjects_grade ON subjects(grade_level);
CREATE INDEX idx_subjects_code ON subjects(code);

-- ================================================================
-- STUDENT ENROLLMENT IN SUBJECTS
-- ================================================================
CREATE TABLE enrollments (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    subject_id      UUID NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,

    -- Progress tracking
    progress_pct    DECIMAL(5,2) DEFAULT 0.00,
    current_topic   JSONB,                       -- { topic_id, subtopic_id }
    mastery_scores  JSONB DEFAULT '{}',          -- { "topic_id": 0.85, ... }
    total_time_mins INTEGER DEFAULT 0,
    last_activity   TIMESTAMPTZ,

    enrolled_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at    TIMESTAMPTZ,

    UNIQUE(user_id, subject_id)
);

CREATE INDEX idx_enrollments_user ON enrollments(user_id);

-- ================================================================
-- PROJECTS (Student-Created)
-- ================================================================
CREATE TABLE projects (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    subject_id      UUID REFERENCES subjects(id),

    -- Project details
    title           VARCHAR(255) NOT NULL,
    description     TEXT,
    status          project_status NOT NULL DEFAULT 'active',
    tags            TEXT[] DEFAULT '{}',
    color_hex       VARCHAR(7) DEFAULT '#6366F1',
    icon            VARCHAR(50) DEFAULT 'book',

    -- Structure
    sections        JSONB DEFAULT '[]',          -- [{id, title, order, content, type}]
    goals           JSONB DEFAULT '[]',          -- [{id, text, completed, due_date}]

    -- AI context
    ai_context      TEXT,                        -- Custom instructions for AI within this project
    ai_interactions INTEGER DEFAULT 0,           -- Total AI queries in this project

    -- Collaboration
    is_shared       BOOLEAN DEFAULT FALSE,
    shared_with     UUID[] DEFAULT '{}',         -- User IDs

    -- Metadata
    due_date        DATE,
    submitted_at    TIMESTAMPTZ,
    grade           VARCHAR(10),                 -- Teacher's grade
    feedback        TEXT,                        -- Teacher's feedback

    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    archived_at     TIMESTAMPTZ
);

CREATE INDEX idx_projects_user ON projects(user_id);
CREATE INDEX idx_projects_subject ON projects(subject_id);
CREATE INDEX idx_projects_status ON projects(status);
CREATE INDEX idx_projects_tags ON projects USING GIN(tags);

-- ================================================================
-- FILES & DOCUMENTS
-- ================================================================
CREATE TABLE files (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    project_id      UUID REFERENCES projects(id) ON DELETE SET NULL,

    -- File info
    filename        VARCHAR(500) NOT NULL,
    original_name   VARCHAR(500) NOT NULL,
    mime_type       VARCHAR(100) NOT NULL,
    file_type       file_type NOT NULL DEFAULT 'document',
    size_bytes      BIGINT NOT NULL,

    -- Storage
    storage_key     TEXT NOT NULL,               -- S3/R2 object key
    storage_bucket  VARCHAR(100) NOT NULL,
    cdn_url         TEXT,                        -- Cloudflare CDN URL
    thumbnail_url   TEXT,                        -- For images/videos

    -- Processing
    is_processed    BOOLEAN DEFAULT FALSE,       -- OCR, virus scan complete
    extracted_text  TEXT,                         -- OCR / text extraction result
    metadata        JSONB DEFAULT '{}',          -- { pages, dimensions, duration, etc. }
    virus_scan      VARCHAR(20) DEFAULT 'pending', -- pending, clean, infected

    -- Organization
    folder_path     TEXT DEFAULT '/',             -- Virtual folder path
    is_pinned       BOOLEAN DEFAULT FALSE,

    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at      TIMESTAMPTZ                  -- Soft delete (30-day retention)
);

CREATE INDEX idx_files_user ON files(user_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_files_project ON files(project_id);
CREATE INDEX idx_files_folder ON files(user_id, folder_path);
CREATE INDEX idx_files_type ON files(file_type);

-- Storage quota per user
CREATE TABLE storage_quotas (
    user_id         UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    used_bytes      BIGINT NOT NULL DEFAULT 0,
    max_bytes       BIGINT NOT NULL DEFAULT 524288000,  -- 500MB default (free tier)
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ================================================================
-- AI CONVERSATIONS
-- ================================================================
CREATE TABLE conversations (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    subject_id      UUID REFERENCES subjects(id),
    project_id      UUID REFERENCES projects(id),

    title           VARCHAR(255),
    is_active       BOOLEAN DEFAULT TRUE,
    message_count   INTEGER DEFAULT 0,
    total_tokens    INTEGER DEFAULT 0,
    total_cost_usd  DECIMAL(10, 6) DEFAULT 0,

    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_conversations_user ON conversations(user_id);

CREATE TABLE messages (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,

    role            VARCHAR(20) NOT NULL,         -- 'user' or 'assistant'
    content         TEXT NOT NULL,

    -- AI metadata (for assistant messages)
    model_used      VARCHAR(50),
    tokens_input    INTEGER,
    tokens_output   INTEGER,
    complexity_score DECIMAL(4,2),
    category        VARCHAR(50),
    cached          BOOLEAN DEFAULT FALSE,
    elapsed_ms      INTEGER,

    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_messages_conversation ON messages(conversation_id);
CREATE INDEX idx_messages_created ON messages(created_at DESC);

-- ================================================================
-- PAYMENTS
-- ================================================================
CREATE TABLE payments (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id),

    -- Payment details
    amount          DECIMAL(10, 2) NOT NULL,
    currency        VARCHAR(3) NOT NULL DEFAULT 'PHP',
    status          payment_status NOT NULL DEFAULT 'pending',

    -- Provider info
    provider        VARCHAR(50) NOT NULL,         -- 'gcash', 'maya', 'stripe', 'bank'
    provider_ref    VARCHAR(255),                  -- External payment reference ID
    provider_data   JSONB DEFAULT '{}',           -- Raw provider response

    -- What was purchased
    plan            subscription_tier,
    plan_duration   VARCHAR(20),                  -- 'monthly', 'quarterly', 'annual'

    -- Metadata
    ip_address      INET,
    device_info     JSONB,

    paid_at         TIMESTAMPTZ,
    expires_at      TIMESTAMPTZ,
    refunded_at     TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_payments_user ON payments(user_id);
CREATE INDEX idx_payments_status ON payments(status);
CREATE INDEX idx_payments_provider_ref ON payments(provider_ref);

-- ================================================================
-- USAGE & ANALYTICS (TimescaleDB Hypertable)
-- ================================================================
CREATE TABLE usage_events (
    time            TIMESTAMPTZ NOT NULL,
    user_id         UUID NOT NULL,
    event_type      VARCHAR(50) NOT NULL,         -- 'ai_query', 'login', 'file_upload', etc.

    -- AI-specific fields
    model           VARCHAR(50),
    tokens_input    INTEGER,
    tokens_output   INTEGER,
    cost_usd        DECIMAL(10, 8),
    complexity_score DECIMAL(4, 2),
    category        VARCHAR(50),
    cached          BOOLEAN DEFAULT FALSE,
    elapsed_ms      INTEGER,

    -- General fields
    subject         VARCHAR(50),
    project_id      UUID,
    ip_address      INET,
    device          VARCHAR(50),
    metadata        JSONB DEFAULT '{}'
);

-- Convert to hypertable for time-series optimization
SELECT create_hypertable('usage_events', 'time');

CREATE INDEX idx_usage_user_time ON usage_events(user_id, time DESC);
CREATE INDEX idx_usage_event_type ON usage_events(event_type, time DESC);
CREATE INDEX idx_usage_model ON usage_events(model, time DESC);

-- ================================================================
-- CONTINUOUS AGGREGATES (Pre-computed analytics)
-- ================================================================

-- Daily usage summary per user
CREATE MATERIALIZED VIEW daily_user_usage
WITH (timescaledb.continuous) AS
SELECT
    time_bucket('1 day', time) AS day,
    user_id,
    COUNT(*) FILTER (WHERE event_type = 'ai_query') AS ai_queries,
    SUM(tokens_input + tokens_output) FILTER (WHERE event_type = 'ai_query') AS total_tokens,
    SUM(cost_usd) FILTER (WHERE event_type = 'ai_query') AS total_cost,
    COUNT(*) FILTER (WHERE cached = TRUE) AS cached_queries,
    COUNT(DISTINCT subject) AS subjects_active,
    COUNT(DISTINCT project_id) FILTER (WHERE project_id IS NOT NULL) AS projects_active
FROM usage_events
GROUP BY time_bucket('1 day', time), user_id;

-- Daily model distribution (for cost optimization)
CREATE MATERIALIZED VIEW daily_model_usage
WITH (timescaledb.continuous) AS
SELECT
    time_bucket('1 day', time) AS day,
    model,
    COUNT(*) AS query_count,
    SUM(tokens_input) AS total_input_tokens,
    SUM(tokens_output) AS total_output_tokens,
    SUM(cost_usd) AS total_cost,
    AVG(elapsed_ms) AS avg_latency_ms
FROM usage_events
WHERE event_type = 'ai_query'
GROUP BY time_bucket('1 day', time), model;

-- ================================================================
-- ROW-LEVEL SECURITY (Multi-tenancy)
-- ================================================================
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE files ENABLE ROW LEVEL SECURITY;
ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments ENABLE ROW LEVEL SECURITY;

-- Students can only see their own data
CREATE POLICY user_own_data ON users
    FOR ALL USING (id = current_setting('app.current_user_id')::UUID);

CREATE POLICY project_own_data ON projects
    FOR ALL USING (
        user_id = current_setting('app.current_user_id')::UUID
        OR current_setting('app.current_user_id')::UUID = ANY(shared_with)
    );

CREATE POLICY file_own_data ON files
    FOR ALL USING (user_id = current_setting('app.current_user_id')::UUID);

-- Parents can see their children's data
CREATE POLICY parent_child_data ON users
    FOR SELECT USING (
        parent_id = current_setting('app.current_user_id')::UUID
    );
