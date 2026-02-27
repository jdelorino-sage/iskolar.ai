# Iskolar.ai — Project Architecture & Technical Blueprint

> **Version:** 1.0.0
> **Author:** Jun — Sage Global Solutions
> **Date:** February 27, 2026
> **Status:** Planning / Pre-Development
> **Domain:** [iskolar.ai](https://iskolar.ai)
> **Tagline:** *"Ang AI tutor ng bawat Pilipinong estudyante."*

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [System Architecture](#2-system-architecture)
3. [AI Agent Orchestrator](#3-ai-agent-orchestrator)
4. [Database Architecture](#4-database-architecture)
5. [Student Projects & Subjects Module](#5-student-projects--subjects-module)
6. [File Management System](#6-file-management-system)
7. [User Security Plan](#7-user-security-plan)
8. [Performance Strategy](#8-performance-strategy)
9. [Payment Integration](#9-payment-integration)
10. [Usage Monitoring & Analytics](#10-usage-monitoring--analytics)
11. [Cloud Deployment](#11-cloud-deployment)
12. [Project Roadmap](#12-project-roadmap)
13. [Environment Setup](#13-environment-setup)

---

## 1. Project Overview

### Mission
**Iskolar.ai** delivers an AI-powered adaptive learning platform for Filipino K-12 students — personalized tutoring, project-based learning, and curriculum-aligned content — accessible on low-bandwidth connections and affordable Android devices.

*"Iskolar"* — Filipino for *Scholar*. Every student deserves to be one.

### Core Principles
- **Cloud-First:** Everything runs in the cloud. No on-premise dependencies.
- **Mobile-First:** Designed for Android smartphones with 2-3GB RAM on 3G/LTE.
- **Claude-Only AI:** Anthropic's Claude is the sole LLM provider. Every interaction is AI-enhanced.
- **Cost-Efficient:** Smart AI routing ensures we never burn tokens on simple queries.
- **Secure-by-Default:** Children's data protection baked into every layer.
- **Filipino-First:** Bilingual (Filipino/English), DepEd K-12 curriculum aligned.

### Tech Stack Summary

```
┌─────────────────────────────────────────────────────────────┐
│                        CLIENT LAYER                         │
├─────────────────────────────────────────────────────────────┤
│  React 19 + TypeScript (Web App — PWA)                      │
│  React Native (Mobile — Future Phase)                       │
│  TailwindCSS 4 + shadcn/ui                                  │
│  Zustand (State) + TanStack Query (Server State)            │
│  Service Worker (Offline Cache)                              │
└──────────────────────────┬──────────────────────────────────┘
                           │ HTTPS / WebSocket
┌──────────────────────────▼──────────────────────────────────┐
│                     API GATEWAY LAYER                        │
├─────────────────────────────────────────────────────────────┤
│  Cloudflare (CDN + WAF + DDoS + Rate Limiting)              │
│  API Gateway: Kong or AWS API Gateway                       │
└──────────────────────────┬──────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────┐
│                    APPLICATION LAYER                         │
├─────────────────────────────────────────────────────────────┤
│  Node.js 22 + Fastify (REST API)                            │
│  Python 3.12 + FastAPI (AI Orchestrator Service)            │
│  WebSocket Server (Real-time chat/tutoring)                 │
│  Bull MQ (Job Queue — async AI tasks, file processing)      │
└──────┬──────────┬──────────┬──────────┬─────────────────────┘
       │          │          │          │
┌──────▼───┐ ┌───▼────┐ ┌──▼───┐ ┌───▼──────────────────────┐
│ Claude   │ │ Vector │ │ File │ │ Database Layer           │
│ AI API   │ │ Store  │ │ Store│ │                          │
│ (Anthropic│ │Pinecone│ │  S3  │ │ PostgreSQL 16 (Primary)  │
│  SDK)    │ │  or    │ │  or  │ │ Redis 7 (Cache/Session)  │
│          │ │Weaviate│ │ R2   │ │ TimescaleDB (Analytics)  │
└──────────┘ └────────┘ └──────┘ └────────────────────────────┘
```

---

## 2. System Architecture

### 2.1 High-Level Architecture Diagram

```
                    ┌──────────────────┐
                    │    STUDENTS /    │
                    │   TEACHERS /     │
                    │    PARENTS       │
                    └────────┬─────────┘
                             │
                    ┌────────▼─────────┐
                    │   Cloudflare     │
                    │   CDN + WAF      │
                    │   Edge Cache     │
                    └────────┬─────────┘
                             │
                    ┌────────▼─────────┐
                    │   Load Balancer  │
                    │   (ALB / NLB)    │
                    └────────┬─────────┘
                             │
              ┌──────────────┼──────────────┐
              │              │              │
     ┌────────▼───┐  ┌──────▼─────┐  ┌────▼────────┐
     │  Web API   │  │    AI      │  │  WebSocket  │
     │  Service   │  │ Orchestrator│  │   Server    │
     │ (Fastify)  │  │ (FastAPI)  │  │ (Socket.io) │
     │            │  │            │  │             │
     │ - Auth     │  │ - Router   │  │ - Chat      │
     │ - CRUD     │  │ - Claude   │  │ - Live      │
     │ - Files    │  │   Models   │  │   Tutor     │
     │ - Payments │  │ - RAG      │  │ - Collab    │
     │ - Admin    │  │ - Cache    │  │             │
     └─────┬──────┘  └─────┬──────┘  └──────┬──────┘
           │               │                │
           └───────────────┼────────────────┘
                           │
        ┌──────────────────┼──────────────────┐
        │                  │                  │
   ┌────▼─────┐    ┌──────▼──────┐    ┌──────▼──────┐
   │PostgreSQL │    │   Redis     │    │ Object Store│
   │  + Timescale│  │  Cluster    │    │  (S3 / R2)  │
   │           │    │             │    │             │
   │ - Users   │    │ - Sessions  │    │ - Uploads   │
   │ - Projects│    │ - AI Cache  │    │ - Documents │
   │ - Subjects│    │ - Rate Limit│    │ - Media     │
   │ - Files   │    │ - Queues    │    │ - Exports   │
   │ - Payments│    │             │    │             │
   │ - Analytics│   │             │    │             │
   └───────────┘    └─────────────┘    └─────────────┘
```

### 2.2 Service Breakdown

| Service | Runtime | Port | Responsibility |
|---------|---------|------|----------------|
| `api-gateway` | Cloudflare / Kong | 443 | Rate limiting, WAF, routing, SSL termination |
| `web-api` | Node.js + Fastify | 3000 | REST API for all CRUD, auth, file, payment operations |
| `ai-orchestrator` | Python + FastAPI | 8000 | AI routing, Claude API calls, RAG pipeline, prompt management |
| `ws-server` | Node.js + Socket.io | 3001 | Real-time tutoring chat, collaboration, live notifications |
| `job-worker` | Node.js + BullMQ | — | Async tasks: file processing, AI batch jobs, email, reports |
| `web-client` | React 19 (PWA) | 5173 | Student/Teacher/Parent interfaces |

### 2.3 Communication Patterns

```
Client ──HTTP/REST──► web-api ──gRPC/HTTP──► ai-orchestrator ──► Claude API
Client ──WebSocket──► ws-server ──Redis PubSub──► ai-orchestrator
web-api ──BullMQ──► job-worker (async processing)
All services ──► PostgreSQL (data), Redis (cache/pubsub), S3 (files)
```

---

## 3. AI Agent Orchestrator

### 3.1 Core Design Philosophy
The AI Orchestrator is the brain of Iskolar.ai. It receives every AI request, classifies complexity, selects the optimal Claude model, and routes accordingly — **minimizing cost while maximizing quality.**

### 3.2 Claude Model Tier Strategy

```
┌─────────────────────────────────────────────────────────────────┐
│                   AI AGENT ORCHESTRATOR                         │
│                                                                 │
│  ┌─────────────┐    ┌──────────────┐    ┌───────────────────┐  │
│  │   INTAKE     │───►│   CLASSIFIER │───►│   MODEL ROUTER    │  │
│  │   (Prompt)   │    │   (Complexity│    │                   │  │
│  │              │    │    Scoring)  │    │  Tier 1: Haiku    │  │
│  └─────────────┘    └──────────────┘    │  Tier 2: Sonnet   │  │
│                                         │  Tier 3: Opus     │  │
│                                         └───────────────────┘  │
│                                                                 │
│  ┌─────────────┐    ┌──────────────┐    ┌───────────────────┐  │
│  │   RESPONSE   │◄──│   POST-PROC  │◄──│   RAG RETRIEVER   │  │
│  │   FORMATTER  │    │   (Safety,   │    │  (Curriculum DB)  │  │
│  │              │    │    Filter)   │    │                   │  │
│  └─────────────┘    └──────────────┘    └───────────────────┘  │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              PROMPT TEMPLATE ENGINE                       │   │
│  │  System prompts, subject-specific contexts, guardrails   │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              USAGE TRACKER & COST LEDGER                  │   │
│  │  Per-user token counts, cost allocation, budget alerts    │   │
│  └─────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

### 3.3 Complexity Classification Engine

The classifier scores each incoming prompt on multiple dimensions to determine the optimal model tier.

See: `apps/ai-orchestrator/src/classifier.py`

### 3.4 Orchestrator Service

See: `apps/ai-orchestrator/src/service.py`

### 3.5 Cost Estimation by Tier

| Model | Input (per 1M tokens) | Output (per 1M tokens) | Avg Query Cost | Use Case |
|-------|----------------------|------------------------|----------------|----------|
| **Haiku 4.5** | ~$0.80 | ~$4.00 | ~$0.002 | Definitions, simple Q&A, translations, greetings |
| **Sonnet 4.5** | ~$3.00 | ~$15.00 | ~$0.01 | Problem solving, essay review, explanations |
| **Opus 4.6** | ~$15.00 | ~$75.00 | ~$0.08 | Thesis planning, deep analysis, multi-step reasoning |

**Projected cost distribution (80/15/5 rule):**
- 80% of queries → Haiku (~$0.002 each)
- 15% of queries → Sonnet (~$0.01 each)
- 5% of queries → Opus (~$0.08 each)
- **Blended average: ~$0.005 per query**
- **10,000 daily users × 20 queries/day = 200K queries/day ≈ $1,000/day AI cost**

### 3.6 Prompt Template Engine

See: `apps/ai-orchestrator/src/templates.py`

---

## 4. Database Architecture

### 4.1 Database Selection

| Database | Purpose | Why |
|----------|---------|-----|
| **PostgreSQL 16** | Primary relational data | ACID compliance, JSONB for flexible schemas, Row-Level Security for multi-tenancy |
| **TimescaleDB** (PG extension) | Time-series analytics | Usage metrics, learning progress over time, cost tracking |
| **Redis 7** | Cache + sessions + queues | Sub-ms reads, session management, AI response caching, BullMQ job queues |
| **Pinecone** (or Weaviate) | Vector embeddings | RAG retrieval of curriculum content for AI context |

### 4.2 PostgreSQL Schema

See: `packages/db/schema/001_initial.sql`

### 4.3 Entity Relationship Summary

```
users (1) ──── (N) enrollments ──── (1) subjects
  │                                        │
  │ (1)                                    │ (0..1)
  ├──── (N) projects ─────────────────────┘
  │           │
  │           ├──── (N) files
  │           │
  │           └──── (N) conversations ──── (N) messages
  │
  ├──── (N) payments
  │
  ├──── (N) sessions
  │
  ├──── (N) usage_events (TimescaleDB)
  │
  └──── (1) storage_quotas
```

---

## 5. Student Projects & Subjects Module

### 5.1 How Students Interact with Projects

```
┌──────────────────────────────────────────────────────────────┐
│                    ISKOLAR.AI DASHBOARD                       │
│                                                              │
│  ┌────────────┐  ┌────────────┐  ┌────────────┐             │
│  │  Math      │  │  Science   │  │  English   │  + Add      │
│  │  Grade 7   │  │  Grade 7   │  │  Grade 7   │  Subject    │
│  │  72% done  │  │  45% done  │  │  88% done  │             │
│  └─────┬──────┘  └────────────┘  └────────────┘             │
│        │                                                     │
│        ▼                                                     │
│  ┌──────────────────────────────────────────────────────┐    │
│  │               MATH — Grade 7 — Q3                     │    │
│  │                                                       │    │
│  │  My Projects                                          │    │
│  │  ┌──────────────────┐  ┌──────────────────┐          │    │
│  │  │ Statistics        │  │ Geometry         │  + New   │    │
│  │  │    Research Paper │  │    Problem Set   │  Project │    │
│  │  │ Due: Mar 15      │  │ Due: Mar 8       │          │    │
│  │  │ 3 files attached │  │ AI: 24 queries   │          │    │
│  │  └──────────────────┘  └──────────────────┘          │    │
│  │                                                       │    │
│  │  Iskolar AI Tutor (Math Context)                       │    │
│  │  AI: Kumusta, Iskolar! Ready to work on Math?         │    │
│  │  You: Help me solve this quadratic equation...        │    │
│  │                                                       │    │
│  │  Topics & Progress                                    │    │
│  │  Integers & Rational Numbers ████████████ 100%        │    │
│  │  Linear Equations           ██████░░░░░░  58%         │    │
│  │  Statistics & Probability    ░░░░░░░░░░░░   0%        │    │
│  └──────────────────────────────────────────────────────┘    │
└──────────────────────────────────────────────────────────────┘
```

### 5.2 Project API Endpoints

```
POST   /api/v1/projects                  Create new project
GET    /api/v1/projects                  List user's projects (with filters)
GET    /api/v1/projects/:id              Get project details
PATCH  /api/v1/projects/:id              Update project
DELETE /api/v1/projects/:id              Soft delete project
POST   /api/v1/projects/:id/archive      Archive project
POST   /api/v1/projects/:id/share        Share with other users
POST   /api/v1/projects/:id/submit       Submit for grading

POST   /api/v1/subjects/enroll           Enroll in a subject
GET    /api/v1/subjects                  List available subjects
GET    /api/v1/subjects/:id/progress     Get subject progress
PATCH  /api/v1/subjects/:id/progress     Update progress

POST   /api/v1/projects/:id/ai           Send AI query within project context
GET    /api/v1/projects/:id/conversations List AI conversations for project
```

---

## 6. File Management System

### 6.1 Architecture

```
┌──────────┐     ┌──────────────┐     ┌────────────────┐
│  Client   │────►│   Web API    │────►│  S3 / R2       │
│  (Upload) │     │  (Presigned  │     │  Object Store  │
│           │     │   URL Gen)   │     │                │
└──────────┘     └──────┬───────┘     └───────┬────────┘
                        │                      │
                        ▼                      ▼
                 ┌──────────────┐     ┌────────────────┐
                 │  PostgreSQL  │     │  Job Worker     │
                 │  (metadata)  │     │  (Processing)   │
                 │              │     │                 │
                 │  - file record│     │  - Virus scan   │
                 │  - quota check│     │  - OCR extract  │
                 │  - permissions│     │  - Thumbnail    │
                 └──────────────┘     │  - Compress     │
                                      └────────────────┘
```

### 6.2 Upload Flow (Presigned URL Pattern)

```
1. Client → POST /api/v1/files/upload-url
   Body: { filename, mimeType, size, projectId? }

2. Server:
   - Validates file type (whitelist only)
   - Checks user quota (used_bytes + size ≤ max_bytes)
   - Generates presigned S3/R2 upload URL (5 min expiry)
   - Creates file record in DB (status: 'uploading')
   - Returns: { uploadUrl, fileId, fields }

3. Client → PUT {uploadUrl} (direct to S3/R2)
   - Uploads file directly to object storage
   - Bypasses our server (saves bandwidth/CPU)

4. Client → POST /api/v1/files/{fileId}/confirm
   - Server verifies file exists in S3
   - Enqueues processing job (virus scan, OCR, thumbnail)
   - Updates file record (status: 'processing')

5. Job Worker processes asynchronously:
   - ClamAV virus scan
   - OCR text extraction (for images/PDFs)
   - Thumbnail generation
   - Updates file record (status: 'ready')
```

### 6.3 File Constraints by Tier

| Tier | Max File Size | Storage Quota | File Types |
|------|--------------|---------------|------------|
| **Free** | 10 MB | 500 MB | Images, PDF, DOCX, TXT |
| **Basic** | 25 MB | 2 GB | + PPTX, XLSX, MP3 |
| **Premium** | 100 MB | 10 GB | + Video (MP4), ZIP |
| **School** | 100 MB | 50 GB (shared) | All types |

### 6.4 Allowed MIME Types (Security Whitelist)

See: `packages/shared/src/constants.ts` — `ALLOWED_MIME_TYPES`

---

## 7. User Security Plan

### 7.1 Authentication Architecture

```
┌──────────────────────────────────────────────────────────────┐
│                    AUTHENTICATION FLOW                         │
│                                                              │
│  ┌──────────┐                         ┌──────────────────┐   │
│  │  Sign Up  │──► Email/Phone OTP ───►│  Verify Identity │   │
│  │           │    (6-digit code)       │  + Parental      │   │
│  │  Login    │──► Password + MFA ────►│    Consent       │   │
│  │           │    (TOTP / SMS)         │    (if < 18)     │   │
│  └──────────┘                         └────────┬─────────┘   │
│                                                │              │
│                                        ┌───────▼─────────┐   │
│                                        │  Issue Tokens    │   │
│                                        │                  │   │
│                                        │  Access Token    │   │
│                                        │  (JWT, 15 min)   │   │
│                                        │                  │   │
│                                        │  Refresh Token   │   │
│                                        │  (Opaque, 30d)   │   │
│                                        │  Stored in       │   │
│                                        │  httpOnly cookie  │   │
│                                        └──────────────────┘   │
└──────────────────────────────────────────────────────────────┘
```

### 7.2 Security Layers

```
Layer 1: NETWORK
├── Cloudflare WAF (OWASP rules, bot protection)
├── DDoS mitigation (Cloudflare)
├── TLS 1.3 everywhere (HSTS enabled)
├── Rate limiting: 100 req/min per IP, 30 req/min per user for AI
└── Geo-blocking (optional: PH-only for beta)

Layer 2: APPLICATION
├── JWT access tokens (RS256, 15-min expiry)
├── Refresh token rotation (single-use, stored as SHA256 hash)
├── CSRF protection (double-submit cookie pattern)
├── Input validation (Zod schemas on every endpoint)
├── SQL injection prevention (parameterized queries only)
├── XSS prevention (Content-Security-Policy headers, DOMPurify)
├── CORS whitelist (only our domains)
└── Request size limits (1MB body default, 100MB for file uploads)

Layer 3: DATA
├── Passwords: Argon2id (memory=64MB, iterations=3, parallelism=4)
├── Encryption at rest: AES-256 (AWS KMS / Cloudflare)
├── PII encryption: Additional field-level encryption for sensitive data
├── Database: Row-Level Security (Postgres RLS)
├── File storage: Server-side encryption (SSE-S3)
├── Secrets management: AWS Secrets Manager / Doppler
└── Audit log: Every data mutation logged with actor, timestamp, IP

Layer 4: CHILD SAFETY (Philippine Data Privacy Act + COPPA-inspired)
├── Parental consent required for users under 18
├── No personal data shared with third parties
├── AI content filtered for age-appropriateness
├── No direct messaging between students (only within AI tutor)
├── Parent dashboard: Full visibility into child's activity
├── Data retention: Auto-delete inactive minor accounts after 2 years
├── Right to erasure: Parents can request complete data deletion
└── DPO registered with NPC (National Privacy Commission)

Layer 5: API SECURITY
├── API key + JWT for service-to-service calls
├── Claude API key: Server-side only, never exposed to client
├── Webhook signature verification (for payment callbacks)
├── Idempotency keys on all write operations
└── Request signing for critical operations (payments, account changes)
```

### 7.3 JWT Token Structure

```javascript
// Access Token Payload (15 min expiry)
{
  "sub": "user-uuid",
  "role": "student",
  "grade": 7,
  "tier": "basic",
  "permissions": ["read:own", "write:own", "ai:basic"],
  "iat": 1709078400,
  "exp": 1709079300,
  "iss": "iskolar.ai"
}
```

See: `packages/shared/src/constants.ts` — `PERMISSIONS`

---

## 8. Performance Strategy

### 8.1 Performance Targets

| Metric | Target | Measurement |
|--------|--------|-------------|
| **API Response (P95)** | < 200ms | Non-AI endpoints |
| **AI Response (P95)** | < 3s (Haiku), < 8s (Sonnet), < 15s (Opus) | From request to first token |
| **Time to Interactive** | < 3s on 3G | PWA initial load |
| **Lighthouse Score** | > 90 | Performance audit |
| **Uptime** | 99.9% | Monthly |
| **Database Queries** | < 50ms (P95) | All queries |
| **File Upload** | Starts within 1s | Presigned URL generation |

### 8.2 Caching Strategy

```
L1: BROWSER CACHE
├── Service Worker (PWA offline cache)
├── Static assets (JS, CSS, images): 1 year
├── API responses: stale-while-revalidate
└── IndexedDB: Offline lesson packs, recent chats

L2: CDN CACHE (Cloudflare)
├── Static assets: Edge-cached globally
├── Curriculum content: 24h TTL
├── Public pages: 1h TTL
└── API: Cache-Control headers per endpoint

L3: APPLICATION CACHE (Redis)
├── AI response cache: 1h TTL (simple queries)
├── User session: 30 min sliding window
├── Subject/curriculum data: 24h TTL
├── Rate limit counters: per-user, per-IP
├── Feature flags: 5 min TTL
└── Leaderboard: 5 min TTL

L4: DATABASE CACHE
├── PostgreSQL shared_buffers: 25% of RAM
├── Connection pooling: PgBouncer (transaction mode)
├── Materialized views: Daily usage aggregates
└── Query plan cache: pg_stat_statements
```

### 8.3 AI-Specific Performance Optimizations

1. **Streaming Responses** — Use Claude's streaming API for all chat interactions
2. **Response Caching** — Cache common curriculum Q&A (Haiku-tier responses)
3. **Prompt Optimization** — Keep system prompts under 2000 tokens, trim history to last 10 turns
4. **Batch Processing** — Nightly batch for progress reports, weekly for mastery scores
5. **Connection Management** — Persistent HTTP/2, connection pool, circuit breaker pattern

### 8.4 Mobile & Low-Bandwidth Optimization

1. **PWA Strategy** — App shell cached, lesson content pre-downloadable, background sync
2. **Data Compression** — Brotli compression, WebP images, JSON minification
3. **Bundle Optimization** — Code splitting per route, target < 150KB initial JS (gzipped)
4. **API Efficiency** — Cursor-based pagination, field selection, ETags

---

## 9. Payment Integration

### 9.1 Payment Providers

- **GCash** (Primary) — 60M+ users, e-wallet, QR Pay
- **Maya** (Secondary) — 35M+ users, e-wallet, QR Pay
- **Stripe** (International) — Visa/MC, Apple/Google Pay

### 9.2 Payment Flow

```
1. Student selects plan → POST /api/v1/payments/create-intent
2. Server creates payment record (status: pending), returns checkoutUrl
3. Student completes payment on GCash/Maya app
4. Provider sends webhook → verify signature → update status → upgrade subscription
5. Background job: Check for expired subscriptions daily
```

### 9.3 Payment Security

- Webhook signatures verified with HMAC-SHA256
- Payment amounts validated server-side
- Idempotency keys prevent double-charging
- PCI DSS compliant (Stripe handles raw card data)
- Payment records immutable (append-only)
- Refund requires admin approval + 2FA

---

## 10. Usage Monitoring & Analytics

### 10.1 Monitoring Stack

- **Metrics:** Prometheus + Grafana
- **Logs:** Grafana Loki
- **Traces:** OpenTelemetry + Jaeger
- **Alerting:** PagerDuty / Slack
- **Product Analytics:** PostHog
- **Business Intelligence:** Metabase

### 10.2 Alerting Rules

| Alert | Condition | Severity |
|-------|-----------|----------|
| AI Spend Spike | Daily cost > 120% of 7-day avg | P1 |
| API Error Rate | > 5% errors in 5 min | P1 |
| AI API Down | 3 consecutive failures | P0 |
| Database CPU | > 80% for 10 min | P2 |
| Payment Failure Rate | > 10% failures in 1 hour | P1 |
| Security: Failed Logins | > 10 from same IP in 5 min | P1 |

---

## 11. Cloud Deployment

### 11.1 Infrastructure (AWS — Asia Pacific Singapore)

- **EKS** (Kubernetes) — 3x t3.large nodes
- **RDS** (PostgreSQL 16) — db.r6g.large + read replica
- **ElastiCache** (Redis 7) — 2x cache.r6g.large
- **S3** — File storage
- **ALB** — Load balancer
- **Cloudflare** — CDN + WAF

### 11.2 Estimated Monthly Cloud Costs (Launch Phase)

| Service | Monthly Cost |
|---------|-------------|
| EKS + EC2 | ~$200 |
| RDS | ~$350 |
| ElastiCache | ~$280 |
| S3 | ~$50 |
| ALB | ~$25 |
| Cloudflare Pro | ~$25 |
| Claude API | ~$1,000 |
| Pinecone | ~$70 |
| SendGrid + Twilio | ~$65 |
| **TOTAL** | **~$2,065/mo** |

### 11.3 CI/CD Pipeline

See: `.github/workflows/ci.yml`

### 11.4 Environment Strategy

| Environment | Branch | AI Model | Database |
|-------------|--------|----------|----------|
| Development | feature/* | Haiku only | Local PG |
| Staging | develop | Haiku+Sonnet | RDS (small) |
| Production | main | All tiers | RDS (prod) |

---

## 12. Project Roadmap

### Phase 1: Foundation (Weeks 1-6)

- Project setup, CI/CD, infrastructure provisioning
- AI Orchestrator (classifier + router + templates)
- Authentication service (JWT + OTP)
- WebSocket server for chat
- Web client MVP (auth, dashboard, AI tutor chat)
- PWA configuration

### Phase 2: Features (Weeks 7-12)

- File management (S3, presigned URLs, OCR, virus scan)
- Project CRUD + sections + AI conversations
- Payment integration (GCash, Maya)
- Subscription management + quota enforcement
- Analytics dashboards
- Parent dashboard

### Phase 3: Launch (Weeks 13-16)

- Beta testing (100 testers)
- Load testing, security audit
- NPC compliance review
- Google Play Store submission (PWA)
- Public launch + marketing

---

## 13. Environment Setup

### 13.1 Prerequisites

```bash
node >= 22.0.0
python >= 3.12
docker >= 24.0
pnpm >= 9.0
```

### 13.2 Project Structure

See the repository root for the actual monorepo layout.

### 13.3 Quick Start

```bash
# Clone and install
git clone https://github.com/your-org/iskolar.git
cd iskolar
pnpm install

# Set up environment
cp .env.example .env
# Edit .env with your Anthropic API key, database URL, etc.

# Start infrastructure (local)
docker-compose up -d  # PostgreSQL, Redis, MinIO

# Start all services in development
pnpm dev

# Services will be available at:
# Web:              http://localhost:5173
# API:              http://localhost:3000
# AI Orchestrator:  http://localhost:8001
# WebSocket:        http://localhost:3001
```

### 13.4 Environment Variables

See: `.env.example`

---

## License

Proprietary — Sage Global Solutions / Iskolar.ai
All rights reserved.
