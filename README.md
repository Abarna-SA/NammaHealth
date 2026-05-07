<p align="center">
  <img src="apps/mobile/assets/icons/app_icon.png" alt="NammaHealth" width="110" style="border-radius: 22px;" />
</p>

<h1 align="center">🏥 நம்ம Health — NammaHealth</h1>

<p align="center">
  <strong>AI-Powered Rural Healthcare Companion for Tamil Nadu</strong><br/>
  <sub>Bridging the 50-km healthcare gap with edge AI, real-time donor networks & bilingual intelligence</sub>
</p>

<p align="center">
  <a href="#"><img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Cloudflare_Workers-Edge_API-F38020?style=for-the-badge&logo=cloudflare&logoColor=white" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Supabase-PostgreSQL_15-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Gemini_2.5-Flash_AI-4285F4?style=for-the-badge&logo=google&logoColor=white" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Hono-TypeScript-E36002?style=for-the-badge&logo=hono&logoColor=white" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Riverpod-State_Mgmt-00B4D8?style=for-the-badge&logo=dart&logoColor=white" /></a>
</p>

<p align="center">
  <a href="#"><img src="https://img.shields.io/badge/API_Latency-<50ms-00C853?style=flat-square" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Database_Tables-17-6C63FF?style=flat-square" /></a>
  <a href="#"><img src="https://img.shields.io/badge/RLS_Policies-17-FF6B6B?style=flat-square" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Languages-Tamil_%2B_English-FF9800?style=flat-square" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Target_Users-37M%2B-4CAF50?style=flat-square" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Infra_Cost-₹0%2Fmonth-8BC34A?style=flat-square" /></a>
</p>

<br/>

> **நம்ம Health** — _Because healthcare shouldn't depend on your postal code._

---

## 📋 Table of Contents

- [The Problem](#-the-problem)
- [Solution Overview](#-solution-overview)
- [Key Features](#-key-features)
  - [AI Health Triage](#-module-1-ai-health-triage)
  - [Blood Donor Network](#-module-2-smart-blood-donor-network)
  - [AI Nutrition Tracker](#-module-3-ai-nutrition-tracker)
- [Architecture](#-architecture)
- [Tech Stack](#-tech-stack)
- [Project Structure](#-project-structure)
- [Security Architecture](#-security-architecture)
- [Database Schema](#-database-schema)
- [API Reference](#-api-reference)
- [Getting Started](#-getting-started)
- [Impact & Metrics](#-impact--metrics)
- [Competitive Advantage](#-competitive-advantage)
- [Roadmap](#-roadmap)
- [License](#-license)

---

## 🚨 The Problem

> **70% of India's population lives in rural areas, yet 75% of healthcare infrastructure is concentrated in cities.**
> — *WHO India Report*

Rural Tamil Nadu faces three compounding healthcare crises that existing apps completely ignore:

<table>
<tr>
<td align="center" width="33%">

### 🚑 Emergency Blindness
Patients travel **30–50 km** to reach the nearest hospital — often not knowing if their symptoms even require emergency care. Every minute of delay costs lives.

</td>
<td align="center" width="33%">

### 🩸 Blood Shortage Crisis
Tamil Nadu requires **4 lakh units/year** but faces chronic shortages. No real-time donor-to-recipient matching system exists for rural areas.

</td>
<td align="center" width="33%">

### 🍽️ Silent Nutritional Harm
Diabetes, hypertension & anemia affect millions of rural families. Most are unaware that their daily idli-sambar diet interacts fatally with their conditions.

</td>
</tr>
</table>

**Every existing solution targets English-speaking urban users.** NammaHealth is built *exclusively* for rural Tamil Nadu — in Tamil, for Tamil.

---

## 🧠 Solution Overview

NammaHealth is a **production-grade, full-stack mobile platform** with three AI-powered modules — all delivered entirely in Tamil:

```
╔═══════════════════════════════════════════════════════════════════╗
║                     நம்ம Health Platform                          ║
╠═══════════════════╦══════════════════════╦═════════════════════════╣
║   🩺 AI Triage    ║   🩸 Blood Network    ║   🍽️ Smart Nutrition   ║
║                   ║                      ║                         ║
║  Tamil symptom →  ║  Blood request →     ║  Text / Voice / Image → ║
║  Gemini AI chat → ║  Scoring engine →    ║  Gemini AI analysis →   ║
║  5-Level risk  →  ║  Geo-matched donor → ║  Condition warnings →   ║
║  Safe actions     ║  Real-time alerts    ║  Healthier swaps        ║
╚═══════════════════╩══════════════════════╩═════════════════════════╝
                              │
          ┌───────────────────┼───────────────────┐
          ▼                   ▼                   ▼
  ┌──────────────┐   ┌───────────────┐   ┌──────────────────┐
  │  Hono API    │   │  Gemini 2.5   │   │  Upstash Redis   │
  │  (CF Workers)│   │  Flash AI     │   │  Rate Limiting   │
  └──────────────┘   └───────────────┘   └──────────────────┘
                              │
                    ┌─────────────────┐
                    │    Supabase     │
                    │  17 Tables      │
                    │  17 RLS Policies│
                    │  25+ Indexes    │
                    └─────────────────┘
```

---

## ✨ Key Features

### 🩺 Module 1: AI Health Triage

An intelligent, multi-turn symptom assessment chatbot powered by **Google Gemini 2.5 Flash** — built specifically for rural healthcare contexts where medical literacy is low and language is a barrier.

| Capability | Detail |
|------------|--------|
| **Conversational Tamil AI** | Users describe symptoms naturally in Tamil; AI responds with culturally grounded medical guidance |
| **5-Level Risk Classification** | `🟢 Green` (self-care) → `🟡 Yellow` (monitor) → `🟠 Orange` (see doctor) → `🔴 Red` (ER now) → `🆘 Critical` (call 108) |
| **Emotion Detection** | Detects panic, anxiety, or calm states and dynamically adapts response tone |
| **Safe Home Actions** | Actionable Tamil first-aid steps — ORS preparation, fever management, wound care |
| **Emergency Auto-Trigger** | Detects life-threatening patterns and instantly surfaces emergency protocols |
| **Session Memory** | Full chat history with AI-generated session summaries for doctor handoff |
| **Structured JSON Output** | Gemini returns typed, validated JSON — never free-form text parsing |

---

### 🩸 Module 2: Smart Blood Donor Network

A real-time, geolocation-powered blood donor-recipient matching system with a custom multi-factor AI scoring engine — the first of its kind for rural Tamil Nadu.

#### Intelligent Matching Engine

```
Score = (Proximity × 0.40) + (Reliability × 0.30) + (Compatibility × 0.20) + (Recency × 0.10)
```

| Factor | Weight | Logic |
|--------|--------|-------|
| **Proximity** | 40% | Haversine distance — auto-expands radius: `10km → 15km → 25km → 50km` |
| **Reliability** | 30% | Donor response rate + historical reliability score |
| **Blood Compatibility** | 20% | Full ABO/Rh matrix with exact-match bonus |
| **Recency** | 10% | Enforces 90-day donation cooldown |

#### Urgency-Based Prioritization

| Urgency Level | Search Radius | Max Expansion |
|---------------|--------------|---------------|
| 🆘 Critical | 25 km | 3× auto-expand |
| 🔴 Urgent | 15 km | 2× auto-expand |
| 🟡 Routine | 10 km | 1.5× auto-expand |

#### Gamification System
> **5-tier badge progression** keeps donors engaged and communities healthy:

`🥉 Bronze` → `🥈 Silver` → `🥇 Gold` → `💎 Platinum` → `👑 Legend`

Tracked metrics: donations count, acceptance rate, average response time, streak count, lives saved.

**Additional Capabilities:**
- 🏥 Hospital & Blood Bank Directory — 8+ Tamil Nadu hospitals with live blood bank inventory
- 🎪 Blood Drive Campaigns — Create and join community donation drives

---

### 🍽️ Module 3: AI Nutrition Tracker

Condition-aware food analysis powered by **Google Gemini 2.0 Flash**, trained on South Indian cuisine with full Tamil bilingual output.

| Feature | Description |
|---------|-------------|
| **Multi-Modal Logging** | Text, voice, or image-based food recognition |
| **Instant Nutritional Analysis** | Calories, protein, carbs, fat, fiber, sugar, sodium — per meal |
| **Condition-Aware Warnings** | Detects harmful food-condition interactions (e.g., high-sugar + diabetes → red alert) |
| **Smart Swap Suggestions** | AI recommends healthier South Indian alternatives (e.g., brown rice over white) |
| **Health Score (0–100)** | Per-meal scoring based on nutritional balance + condition safety |
| **Bilingual Output** | All analysis delivered in Tamil and English simultaneously |
| **Daily/Weekly Dashboard** | Aggregated nutrition tracking with personalized goal progress |
| **Adaptive Profile** | Personalized to age, weight, height, BMI, activity level, dietary preference |

---

## 🏗️ Architecture

### Clean Architecture + Domain-Driven Design

```
┌─────────────────────────────────────────────────────────────────┐
│                      PRESENTATION LAYER                          │
│     Flutter Screens  │  Riverpod Providers  │  Material Design 3 │
├─────────────────────────────────────────────────────────────────┤
│                         DATA LAYER                               │
│      Repositories  │  Domain Models  │  Dio HTTP Client          │
├─────────────────────────────────────────────────────────────────┤
│                         CORE LAYER                               │
│    Theme  │  GoRouter  │  SecureStorage  │  Constants  │  Utils  │
├─────────────────────────────────────────────────────────────────┤
│                          API LAYER                               │
│     Hono Routes  │  Zod Validation  │  JWT Auth  │  Rate Limit   │
├─────────────────────────────────────────────────────────────────┤
│                    INFRASTRUCTURE LAYER                          │
│   Supabase (PostgreSQL 15)  │  Gemini AI  │  Upstash Redis       │
└─────────────────────────────────────────────────────────────────┘
```

**Design Principles:**
- ✅ **Clean Architecture** — strict layer separation, zero cross-contamination
- ✅ **Domain-Driven Design** — 4 bounded contexts (Auth, Triage, Blood, Nutrition)
- ✅ **Repository Pattern** — data sources abstracted behind interfaces
- ✅ **Edge-First** — Cloudflare Workers for global sub-50ms response times
- ✅ **Privacy-Preserving** — on-device auth storage, minimum data exposure

---

## 🛠️ Tech Stack

| Layer | Technology | Why It Was Chosen |
|-------|-----------|-------------------|
| **Mobile App** | Flutter 3.x + Dart | Single codebase for Android + iOS; native performance |
| **State Management** | Riverpod 2.x | Compile-safe, testable, zero runtime exceptions |
| **Navigation** | GoRouter | Declarative routing with deep-link support |
| **API Client** | Dio | Built-in interceptors for auth token refresh + retry |
| **Secure Storage** | FlutterSecureStorage | AES-encrypted keychain — zero plaintext credentials |
| **Backend Runtime** | Cloudflare Workers | V8-isolated edge compute; zero cold starts; global PoPs |
| **API Framework** | Hono.js | Ultra-fast, TypeScript-native, Zod-integrated |
| **Database** | Supabase (PostgreSQL 15) | RLS, real-time subscriptions, managed backups |
| **AI Engine** | Google Gemini 2.0 / 2.5 Flash | Structured JSON output, native multilingual Tamil |
| **Caching / Rate Limiting** | Upstash Redis | Serverless Redis — per-IP rate limiting at edge |
| **Authentication** | Custom JWT (HS256) | Full control over token lifecycle + revocation |
| **Validation** | Zod | Runtime type-safe validation on every API boundary |

---

## 📁 Project Structure

```
NammaHealth/
├── apps/
│   └── mobile/                         # 📱 Flutter Mobile Application
│       ├── lib/
│       │   ├── core/                   # Shared foundation
│       │   │   ├── constants/          # Design tokens, colors, app config
│       │   │   ├── network/            # Dio client + auth interceptors
│       │   │   ├── providers/          # Global Riverpod providers
│       │   │   ├── router/             # GoRouter navigation graph
│       │   │   └── storage/            # FlutterSecureStorage wrapper
│       │   ├── data/
│       │   │   ├── models/             # User, Triage, Blood, Nutrition DTOs
│       │   │   └── repositories/       # Repository pattern implementations
│       │   └── presentation/
│       │       └── screens/            # 19 screens across 5 modules
│       │           ├── auth/           # Splash, Onboarding, Login, Register
│       │           ├── home/           # Dashboard, Main Navigation Shell
│       │           ├── triage/         # AI Chat, History, Session Detail
│       │           ├── blood/          # Donor Registration, Requests, Campaigns
│       │           └── nutrition/      # Food Log, AI Analysis, Profile
│       └── assets/                     # App icons, onboarding illustrations
│
├── cloudflare/                         # ⚡ Cloudflare Worker — Edge API
│   └── src/
│       ├── index.ts                    # Hono app entry + CORS + route mounting
│       ├── middleware/
│       │   ├── auth.ts                 # JWT Bearer verification middleware
│       │   └── rate-limit.ts           # Redis-backed per-IP rate limiting
│       ├── routes/
│       │   ├── auth.ts                 # OTP login, JWT issue/refresh/logout
│       │   ├── triage.ts               # AI symptom chat + risk assessment
│       │   ├── blood.ts                # Donor CRUD, request matching, campaigns
│       │   ├── nutrition.ts            # AI food analysis + daily tracking
│       │   ├── hospitals.ts            # Tamil Nadu hospital directory
│       │   └── medicines.ts            # Medicine database lookup
│       └── services/
│           └── matching-engine.ts      # 🧮 Blood donor scoring algorithm
│
└── supabase/                           # 🗄️ Database Layer
    ├── migrations/
    │   └── 20260326000000_initial_schema.sql  # 17 tables, RLS, indexes, triggers
    └── seed.sql                        # TN hospitals, medicines, blood bank data
```

---

## 🛡️ Security Architecture

Security is not an afterthought — every layer is hardened:

| Layer | Implementation | Threat Mitigated |
|-------|---------------|-----------------|
| **Authentication** | Custom JWT HS256 — no Supabase Auth dependency | Token forgery, vendor lock-in |
| **Token Strategy** | Access (15 min) + Refresh with rotation | Session hijacking, replay attacks |
| **Token Storage** | `FlutterSecureStorage` (AES keychain) | Plaintext credential exposure |
| **API Protection** | Bearer token on every protected route | Unauthorized access |
| **Rate Limiting** | Upstash Redis — 120 req/min per IP | DDoS, brute-force, abuse |
| **Input Validation** | Zod schemas on every endpoint | SQL injection, malformed payloads |
| **Database Security** | RLS policies on all 17 tables | Cross-user data leakage |
| **CORS** | Whitelist-based origin restriction | Cross-origin attacks |
| **Secrets** | Cloudflare Worker Secrets (encrypted at rest) | Credential exposure in source |
| **OTP System** | Time-based, single-use, auto-expiring codes | SMS phishing, OTP replay |

---

## 🗄️ Database Schema

**17 production-grade tables** across 4 bounded DDD contexts, every table featuring UUID primary keys, audit columns, soft deletes, and optimistic locking.

```mermaid
erDiagram
    users ||--o{ otp_codes : generates
    users ||--o{ refresh_tokens : owns
    users ||--o{ triage_sessions : starts
    users ||--o{ blood_donors : registers_as
    users ||--o{ blood_requests : creates
    users ||--o{ donor_responses : gives
    users ||--o{ nutrition_profiles : has
    users ||--o{ nutrition_logs : records

    triage_sessions ||--o{ triage_messages : contains

    blood_requests ||--o{ donor_responses : receives
    blood_donors   ||--o{ donor_responses : sends
    blood_donors   ||--|| donor_stats : tracked_by
    blood_campaigns ||--o{ campaign_participants : has

    hospitals ||--o{ blood_bank_inventory : maintains
```

**Bounded Contexts:**

| Context | Tables | Key Features |
|---------|--------|-------------|
| **Auth & Core** | `users`, `otp_codes`, `refresh_tokens`, `hospitals`, `medicines` | OTP auth, JWT rotation, hospital directory |
| **Triage** | `triage_sessions`, `triage_messages` | Multi-turn AI sessions, risk history |
| **Blood Platform** | `blood_donors`, `blood_requests`, `donor_responses`, `donor_stats`, `notification_logs`, `blood_campaigns`, `campaign_participants`, `blood_bank_inventory` | Real-time matching, gamification, campaigns |
| **Nutrition** | `nutrition_profiles`, `nutrition_logs` | Condition-aware tracking, goal management |

**Infrastructure guarantees across all 17 tables:**
- 🔑 UUID v4 primary keys
- 🔗 Foreign key constraints (no orphaned records)
- 📋 Audit columns (`created_at`, `updated_at`)
- 🗑️ Soft deletes (`deleted_at`)
- 🔒 Row Level Security policies
- ⏱️ Auto-update triggers
- 📊 25+ composite indexes

---

## 📡 API Reference

**Base URL:** `https://nammahealth-worker.nammahealth.workers.dev/api/v1`

### Auth

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| `POST` | `/auth/send-otp` | Public | Send OTP to phone number |
| `POST` | `/auth/verify-otp` | Public | Verify OTP → issue JWT access + refresh tokens |
| `POST` | `/auth/refresh` | Public | Rotate refresh token → new access token |
| `POST` | `/auth/logout` | 🔒 Bearer | Revoke refresh token |

### Hospitals & Medicines

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| `GET` | `/hospitals` | Public | List all Tamil Nadu hospitals |
| `GET` | `/hospitals/nearby` | Public | Find nearest hospitals by coordinates |
| `GET` | `/medicines` | 🔒 Bearer | Search medicine database |

### AI Triage

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| `POST` | `/triage/chat` | 🔒 Bearer | Send symptom message → AI risk assessment |
| `GET` | `/triage/sessions` | 🔒 Bearer | List all user triage sessions |
| `GET` | `/triage/sessions/:id` | 🔒 Bearer | Get full session with all messages |

### Blood Platform

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| `POST` | `/blood/donors/register` | 🔒 Bearer | Register as blood donor with geo-location |
| `POST` | `/blood/requests` | 🔒 Bearer | Create blood request → triggers AI matching |
| `PATCH` | `/blood/requests/:id/respond` | 🔒 Bearer | Accept or decline a matched blood request |
| `GET` | `/blood/donors/stats` | 🔒 Bearer | Get donor gamification stats + badges |

### AI Nutrition

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| `POST` | `/nutrition/log` | 🔒 Bearer | AI food analysis + save nutrition log |
| `GET` | `/nutrition/summary/today` | 🔒 Bearer | Today's aggregated nutrition totals |
| `GET` | `/nutrition/history` | 🔒 Bearer | Historical logs with filtering |
| `PUT` | `/nutrition/profile` | 🔒 Bearer | Update nutrition profile + health goals |

> All endpoints return a unified response shape:
> ```json
> { "success": true, "data": { ... } }
> { "success": false, "error": { "code": "NOT_FOUND", "message": "..." } }
> ```

---

## 🚀 Getting Started

### Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| Flutter SDK | 3.x+ | Mobile development |
| Node.js | 18+ | Cloudflare Worker development |
| Wrangler CLI | Latest | Cloudflare deployment |
| Supabase Account | Free tier | Database hosting |
| Google AI Studio | Free tier | Gemini API key |

### 1️⃣ Clone the Repository

```bash
git clone https://github.com/SiddhuSaai/NammaHealth.git
cd NammaHealth
```

### 2️⃣ Database Setup (Supabase)

```bash
# In your Supabase project → SQL Editor, run in order:
# 1. supabase/migrations/20260326000000_initial_schema.sql  (17 tables + RLS + indexes)
# 2. supabase/seed.sql  (Tamil Nadu hospitals, medicines, blood bank data)
```

### 3️⃣ Backend — Cloudflare Worker

```bash
cd cloudflare

# Install dependencies
npm install

# Configure local secrets
cp .env.example .dev.vars
# Fill in: SUPABASE_URL, SUPABASE_SERVICE_KEY, JWT_SECRET, GEMINI_API_KEY, UPSTASH_REDIS_REST_URL, UPSTASH_REDIS_REST_TOKEN

# Run locally (http://localhost:8787)
npx wrangler dev

# Deploy to production
npx wrangler secret put SUPABASE_URL
npx wrangler secret put SUPABASE_SERVICE_KEY
npx wrangler secret put JWT_SECRET
npx wrangler secret put GEMINI_API_KEY
npx wrangler secret put UPSTASH_REDIS_REST_URL
npx wrangler secret put UPSTASH_REDIS_REST_TOKEN
npx wrangler deploy
```

### 4️⃣ Mobile App — Flutter

```bash
cd apps/mobile

# Install Flutter dependencies
flutter pub get

# Configure environment
cp .env.example .env
# Fill in: API_BASE_URL (your Cloudflare Worker URL)

# Run on connected device or emulator
flutter run --dart-define-from-file=.env

# Build production APK
flutter build apk --release --dart-define-from-file=.env
```

---

## 📊 Impact & Metrics

| Metric | Value |
|--------|-------|
| 🎯 **Target Population** | 37M+ rural Tamil Nadu residents |
| ⚡ **API Latency** | <50ms (Cloudflare Edge — global PoPs) |
| 🤖 **AI Processing** | <3s per triage / nutrition analysis |
| 🗄️ **Database Design** | 17 tables, 17 RLS policies, 25+ optimized indexes |
| 💰 **Monthly Infrastructure Cost** | ₹0 (100% free-tier: Cloudflare + Supabase + Gemini) |
| 🌐 **Languages** | Full Tamil + English bilingual |
| 📴 **Offline Capability** | Auth persistence via AES-encrypted local storage |
| 🔒 **Security Surface** | Zero hardcoded secrets, zero plaintext storage |

---

## 🏆 Competitive Advantage

| Dimension | Generic Health Apps | **NammaHealth** |
|-----------|--------------------|--------------------|
| **Language** | English only | Native Tamil AI + UI |
| **Target Audience** | Urban, literate users | Rural Tamil Nadu — purpose-built |
| **AI Triage** | Keyword-matching chatbot | Emotion-detecting, 5-level risk classifier |
| **Blood Matching** | Manual search / call | AI-scored + geo-aware + gamified network |
| **Nutrition** | Generic calorie tracker | South Indian DB, condition-linked warnings |
| **Architecture** | Monolithic, server-bound | Clean Architecture, DDD, edge-deployed |
| **Infrastructure Cost** | ₹5,000–₹50,000/month | ₹0/month (free tiers) |
| **Response Time** | 200–500ms | <50ms (Cloudflare Edge) |
| **Cold Starts** | Yes (serverless functions) | Zero (V8 isolates) |

---

## 🗺️ Roadmap

**Completed ✅**
- [x] AI Triage with multi-turn Tamil conversation
- [x] Blood donor matching with multi-factor scoring engine
- [x] AI nutrition analysis with condition-aware warnings
- [x] Custom JWT authentication with refresh rotation
- [x] Bilingual Tamil + English support across all modules
- [x] Rate limiting, CORS, and security hardening
- [x] Hospital & blood bank directory with geolocation

**In Progress 🔄**
- [ ] Push notifications (FCM) for real-time blood request alerts
- [ ] Voice-based Tamil triage for low-literacy users
- [ ] Offline-first SQLite sync for zero-connectivity areas

**Planned 🗓️**
- [ ] Integration with Tamil Nadu 108 Emergency Service API
- [ ] Community health worker (ASHA/ANM) admin dashboard
- [ ] Predictive analytics for seasonal disease outbreaks
- [ ] Telemedicine integration with registered rural physicians
- [ ] iOS App Store + Google Play Store release

---

## 📂 Additional Documentation

| Document | Description |
|----------|-------------|
| [`IMPLEMENTATION_PLAN.md`](IMPLEMENTATION_PLAN.md) | Full technical implementation blueprint |
| [`NammaHealth_PS_Blueprint.md`](NammaHealth_PS_Blueprint.md) | Problem statement & solution architecture |
| [`NammaHealth_Judge_QA.md`](NammaHealth_Judge_QA.md) | Deep-dive technical Q&A |
| [`Brain.md`](Brain.md) | Architecture decisions & design rationale |

---

## 📄 License

This project is **proprietary**. All rights reserved © NammaHealth Team.

Unauthorized copying, distribution, or modification of this software without explicit written permission is strictly prohibited.

---

<p align="center">
  <sub>Built with ❤️ for Tamil Nadu's 37 million rural families</sub><br/><br/>
  <strong>நம்ம Health — ஏழைகளுக்கும் தரமான சுகாதாரம்.</strong><br/>
  <sub><em>"Quality healthcare for everyone — regardless of where they were born."</em></sub>
</p>
