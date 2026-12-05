# Avira — Aviation Fuel Marketplace
## Developer Reference for Claude Code

---

## What We Are Building

Avira is a **B2B aviation fuel marketplace** that connects aircraft operators (pilots, airlines, charter operators) with fuel suppliers at airports. The problem it solves: aviation fuel procurement today is fragmented, phone-based, and opaque on pricing. Avira digitises the entire lifecycle — discovery, ordering, escrow payment, and delivery confirmation — for both buyer and seller.

The product is **safety-adjacent**: aviation fuel errors have real consequences. The software must be correct, auditable, and reliable. Enterprise grade here means: zero data races, full audit trails, idempotent operations, real-time state propagation, and strict access control — not just clean UI.

---

## Sub-Projects

| Directory | Stack | Platform | Role |
|---|---|---|---|
| `avira_aviations_pilot/` | Flutter + Riverpod | iOS / Android mobile | Pilot (buyer) app |
| `avira_aviations_suppliers/` | Flutter + Riverpod | Web + tablet | Supplier (seller) app |
| `payment-server/` | Python FastAPI | Server | TrustAp escrow broker |

All three share one **Supabase** project as the primary data layer.

Root files:
- `unified_schema.sql` — authoritative Supabase schema (idempotent, re-runnable)
- `unified_seed.sql` — development seed data (airports, test accounts)

---

## Commands

### Pilot App
```bash
cd avira_aviations_pilot
flutter pub get
flutter run
flutter analyze
```

### Supplier App
```bash
cd avira_aviations_suppliers
flutter pub get
flutter run              # local dev via .env
flutter analyze

# Production / CI build — credentials via dart-define, not .env
flutter build web --release \
  --dart-define=SUPABASE_URL=$SUPABASE_URL \
  --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY
```

### Payment Server
**Always use the `box` conda environment for Python work — no exceptions.**
```bash
cd payment-server
conda run -n box pip install -r requirements.txt
conda run -n box python main.py                   # starts at http://localhost:3000
conda run -n box python -m py_compile main.py     # syntax check only

# Docker (production / staging)
docker-compose up --build
```

---

## Environment Variables

Copy `.env.example` → `.env` in each sub-directory.

### Pilot App (`avira_aviations_pilot/.env`)
```
SUPABASE_URL=
SUPABASE_ANON_KEY=
PAYMENT_SERVER_URL=http://localhost:3000
```

### Supplier App (`avira_aviations_suppliers/.env`)
```
SUPABASE_URL=
SUPABASE_ANON_KEY=
```

### Payment Server (`payment-server/.env`)
```
# TrustAp
TRUSTAP_API_KEY=
TRUSTAP_BASE_URL=https://dev.stage.trustap.com/api/v1   # staging default
TRUSTAP_ACTIONS_URL=https://actions.stage.trustap.com
TRUSTAP_REDIRECT_URI=https://aviraaviation.com
TRUSTAP_WEBHOOK_SECRET=          # required in production; enables Basic-Auth webhook verification
TRUSTAP_WEBHOOK_USERNAME=trustap # default

# Supabase — SERVICE ROLE KEY (bypasses RLS). Never use in Flutter apps.
SUPABASE_URL=
SUPABASE_SERVICE_ROLE_KEY=

# Server config
PORT=3000
ENV=development          # set to "production" to enable startup guard for missing secrets
ALLOWED_ORIGIN=*         # comma-separated origins in production
STALE_ORDER_TIMEOUT=1800 # seconds before stale orders are cleaned up
SYNC_INTERVAL=60         # background payment sync interval (seconds)
```

---

## Domain Model: Aviation Fuel

### Fuel Types
Aviation fuel selection is aircraft-specific — the wrong fuel type can destroy an engine or cause an accident. The platform must always surface the correct fuel for the aircraft type.

| Enum | DB / Display value | Used by | Notes |
|---|---|---|---|
| `FuelType.jetA` | `Jet-A` / `Jet-A1` | Commercial jets, turboprops | Standard kerosene-based jet fuel. Jet-A1 has a lower freeze point (−52 °C vs −47 °C) and is the international standard; treat as interchangeable in the app. |
| `FuelType.avgas100LL` | `Avgas 100LL` | Piston-engine GA aircraft | 100 octane, Low Lead. Cannot be used in turbine engines. |
| `FuelType.saf` | `SAF` | Any jet/turboprop accepting SAF | Sustainable Aviation Fuel — bio-based drop-in replacement for Jet-A. Increasingly mandated by operators and regulated. Premium price. |

**Parser:** The DB stores values as strings with historical variants (`jet-a`, `jet_a`, `Jet-A1`, etc.). The `_parseFuelType()` function in `app_providers.dart` normalises all of them. Always route fuel type strings through this parser; never compare raw strings to fuel type labels.

### Pricing Model
- Prices are set **per supplier per airport** in `suppliers_at_airport.price_per_litre_gbp`
- Currency: **GBP** throughout (all `_gbp` suffixed columns)
- Order total = `quantity_litres × price_per_litre_gbp` (computed at request time and stored in `fuel_requests.total_gbp`)
- Min order: 500 litres (schema default). Max: 50,000 litres. Overridable per supplier-airport.
- Prices are live — pilots see the price at browse time. If a supplier updates price between browse and checkout, the locked price at request creation time applies.

### Airport Model
- Airports are identified by **IATA code** (primary key in the app) and **ICAO code**
- The global `airports` table is a master reference list maintained by Avira (not by suppliers)
- Suppliers opt into airports via `suppliers_at_airport` — this is the source of truth for "which suppliers operate where"
- A supplier can serve multiple airports; an airport can have multiple suppliers (competition is the point)

---

## Order Lifecycle

This is the core business flow. Every screen in both apps is built around this state machine.

```
Pilot submits request
        │
        ▼
    [pending]           ← order exists in DB, no payment yet
        │
        ▼
[payment_pending]       ← pilot has initiated TrustAp checkout
        │
        ▼
 [payment_held]         ← TrustAp has captured funds into escrow
        │
        ▼
[supplier_notified]     ← payment server has written this status + triggered notification
        │
        ├──→ [accepted]         ← supplier confirms they will fulfill the order
        │         │
        │         ▼
        │    [in_progress]      ← fueling physically underway
        │         │
        │         ▼
        │     [completed]       ← fuel delivered; escrow released to supplier
        │
        ├──→ [rejected]         ← supplier cannot fulfill (with reason); pilot refunded
        │
        ├──→ [info_requested]   ← supplier needs clarification before accepting
        │         │
        │         └──→ back to supplier review once pilot responds
        │
        └──→ [cancelled]        ← pilot cancels before payment_held, or system error
```

**Transition ownership:**
- `pending` → `payment_pending` → `payment_held` → `supplier_notified`: **payment server only** (via TrustAp webhooks writing to Supabase with service role key)
- `supplier_notified` → `accepted` / `rejected` / `info_requested`: **supplier app** (L0 or L1)
- `accepted` → `in_progress` → `completed`: **supplier app**
- `cancelled`: **payment server** (stale order sweep) or **pilot app** (pre-payment)

Never allow the Flutter apps to write payment-state transitions (`payment_pending`, `payment_held`, `supplier_notified`). These must only come from the payment server.

---

## Supplier Access Model: L0 and L1

The supplier app has two tiers. This reflects the real-world structure of a fuel company: head office management vs. ground operations staff.

### L0 — HQ Owner (`profiles.role = 'supplier_hq'`)

The company administrator. One per company (the first user to register the HQ).

**Can do everything:**
- Register the company on Avira (`/signup/hq` → `create_supplier_hq` RPC)
- Add/remove airports the company serves
- Set fuel types and price per litre per airport
- View revenue analytics and order history
- View and manage L1 agents (suspend/reinstate via `set_agent_active` RPC)
- View, rotate, and share the company access token (Settings → Org Settings)
- Edit company profile (name, contact details)

### L1 — Agent (`profiles.role = 'supplier_agent'`)

Ground operations staff. Multiple per company.

**Can do:**
- View all orders for their company
- Accept, reject, request info, mark in-progress, mark completed
- View notifications
- Edit their own personal profile

**Cannot do:**
- Access analytics
- Manage airports or pricing
- See or rotate the access token
- Manage other agents

### How Agents Join
1. L0 registers the company → receives a 16-character uppercase `access_token` from the `create_supplier_hq` RPC
2. L0 shares this token with their staff out-of-band (shown in Settings after login)
3. L1 goes to `/signup`, enters their personal details + the access token
4. On signup: token is validated, L1's `profiles.hq_profile_id` is set, they join the company
5. Token has an 8-hour TTL from generation/last rotation. L0 can rotate it at any time.

### Key Riverpod Providers (Supplier App)
| Provider | Returns | Purpose |
|---|---|---|
| `userRoleProvider` | `String?` | Raw role from `profiles.role` |
| `isHQUserProvider` | `bool` | True if L0; gate UI sections behind this |
| `currentHqIdProvider` | `String?` | Resolves HQ UUID for both L0 (owner lookup) and L1 (metadata) |
| `hqAgentsProvider` | `List<Map>` | All L1 agents under this HQ; L0 only (RPC-enforced) |
| `ordersProvider` | `AsyncValue<List<OrderModel>>` | Real-time order stream via `v_supplier_orders` |
| `filteredOrdersProvider` | `AsyncValue<List<OrderModel>>` | Orders filtered by status, airport, search query |
| `airportsProvider` | `AsyncValue<List<AirportModel>>` | This supplier's operating airports |
| `dashboardKpisProvider` | `AsyncValue<DashboardKpis>` | KPI aggregates derived from `ordersProvider` |

---

## Database Schema

### Tables
| Table | Purpose |
|---|---|
| `profiles` | Universal user table. `role` IN ('pilot', 'supplier_hq', 'supplier_agent', 'admin'). `hq_profile_id` links supplier staff to their company. `is_active` allows L0 to suspend agents. |
| `pilot_profiles` | Pilot-specific: license number, aircraft registration, aircraft type, airline operator, preferred fuel type |
| `supplier_hq_profiles` | Fuel companies. `access_token` (16-char, rotatable). `token_expires_at` (8-hour TTL). `owner_profile_id` is the L0 user. |
| `suppliers_at_airport` | Junction: supplier ↔ airport with `fuel_types_available[]`, `price_per_litre_gbp`, `minimum_order_litres`, `maximum_order_litres`, `operating_hours_start/end` |
| `airports` | Global master airport list. IATA + ICAO codes, coordinates, timezone, terminals. Managed by Avira, not suppliers. |
| `fuel_requests` | Orders. Contains locked price at time of request, quantity, fuel type, aircraft reg, all timestamps per status transition. |
| `notifications` | Per-user feed. `recipient_profile_id`, `fuel_request_id`, `type`, `is_read`. |
| `order_status_history` | Append-only audit log of every status change. `from_status`, `to_status`, `changed_at`, `changed_by`, `note`. |

### View: `v_supplier_orders`
Always use this view in the supplier app — never query `fuel_requests` directly. The view enforces that a supplier only sees orders where `owner_profile_id = auth.uid()`. Joins in pilot name, aircraft registration, airport name, and IATA code so the supplier app doesn't need to join manually.

### RPCs
| RPC | Who calls it | What it does |
|---|---|---|
| `create_supplier_hq` | L0 signup | Creates `supplier_hq_profiles` row, generates `access_token`. Returns `{hq_id, access_token}`. |
| `get_hq_agents` | L0 only | Returns all `profiles` rows where `hq_profile_id = p_hq_id` and `role = 'supplier_agent'` |
| `get_hq_token_info` | L0 only | Returns `{access_token, token_expires_at, is_expired}` for the HQ |
| `refresh_hq_access_token` | L0 only | Rotates the token (new random value), resets TTL. Returns new `{access_token, token_expires_at}` |
| `set_agent_active` | L0 only | Sets `profiles.is_active` for an agent. False = suspended (cannot log in). |

### Deploying Schema
```bash
# Paste unified_schema.sql into Supabase SQL Editor → Run
# It is idempotent (safe to re-run on an existing database)
# Always deploy before running apps against a new Supabase project
# unified_seed.sql populates airports and test accounts for local dev
```

---

## Payment Server Responsibilities

The payment server (`payment-server/main.py`) is the **only** component that uses `SUPABASE_SERVICE_ROLE_KEY`. It:

1. **Initiates TrustAp escrow transactions** when the pilot app calls `/create-transaction`
2. **Receives TrustAp webhooks** at `/webhook/trustap` and translates payment events into Supabase order status updates
3. **Runs a background sweep** every `SYNC_INTERVAL` seconds to:
   - Mark stale orders (`payment_pending` with no activity after `STALE_ORDER_TIMEOUT`) as `cancelled`
   - Re-sync any payment statuses that webhooks may have missed
4. **Rate-limits** all endpoints via slowapi
5. **Verifies webhook authenticity** via Basic-Auth in production (requires `TRUSTAP_WEBHOOK_SECRET`)

The server must be running for pilots to complete payment. Supplier order processing (accept/reject/complete) does not require the payment server — those are direct Supabase writes.

---

## Flutter Architecture Conventions

### State Management (Riverpod)
- `StreamProvider` — live data from Supabase Realtime (orders, notifications)
- `FutureProvider` — one-shot fetches (airports, agents, org profile, token info)
- `FutureProvider.autoDispose` — fetches that should cancel when the screen is dismissed
- `StateProvider` — local UI state (filters, selected items, dismissed banners)
- `Provider` (derived) — computed values from other providers (KPIs, filtered lists, role booleans)

### Navigation (GoRouter)
Both apps use GoRouter with auth redirect guards. Redirect evaluates on every navigation event:
- Unauthenticated → force to `/login`
- Authenticated on public route → force to home (`/dashboard` for supplier, home screen for pilot)

### Design Systems
These are the visual foundations. **Never use hardcoded color values or raw `Color(0x...)` literals anywhere.**

**Pilot app** — tokens in `lib/core/design_system/`:
- Colors: `AppColors.*`
- Text: `AppTextStyles.*`
- Spacing: `AppSpacing.*`, `AppDimensions.*`
- Components: `AppButton`, `AppCard`, `AppInputField`, `AppBar`, `AppNavBar`, `AppBadge`, `AppDialog`, `AppSkeleton`, `AppEmptyState`, `AppAvatar`

**Supplier app** — tokens in `lib/design_system/`:
- Colors: `AppColors.*` (in `colors.dart`)
- Text: `AppTypography.*`
- Spacing: `AppSpacing.*`
- Components: `DSButton`, `DSCard`, `DSInput`, `DSBadge`, `DSFilterBar`, `DSTabs`, `DSPageHeader`, `DSStatCard`, `DSEmptyState`, `DSLoadingSkeleton`, `DSNotificationItem`, `DSStatusTimeline`, `DSActivityFeed`, `DSAlertBanner`, `DSDrawer`

---

## Feature Map: What Each Screen Does

### Pilot App
| Screen | Purpose | Key providers / services |
|---|---|---|
| Splash | Auth state check + routing | `authStateProvider` |
| Onboarding | First-run walkthrough (3 pages) | — |
| Login / Signup / Reset Password | Auth via Supabase Auth | `authProvider` |
| Home | Recent orders + "Request Fuel" CTA | `recentOrdersProvider` |
| Airport List / Map View | Browse airports where suppliers operate | `fuelSupplierRepository` |
| Supplier List | Suppliers at a selected airport | `fuelSupplierRepository` |
| Supplier Profile | Supplier details, reviews, fuel types + price | `fuelSupplierRepository` |
| Fuel Request Details | Select fuel type + quantity → review order | — |
| Fuel Payment | TrustAp checkout flow via `PaymentService` | `PaymentService`, payment server |
| Payment Awaiting | Polling/realtime wait for `payment_held` | `ordersProvider` |
| Fuel Request Sent | Confirmation screen | — |
| Orders | Full order history with status | `ordersProvider` |
| Order Detail | Single order with status timeline | — |
| Notifications | Notification feed | `notificationProvider` |
| Profile | View/edit profile, change password, delete account, FAQ, Privacy, About | `profileProvider` |

### Supplier App
| Screen | Who | Purpose | Key providers |
|---|---|---|---|
| Login | All | Email + password auth | `authStateProvider` |
| Agent Signup (`/signup`) | L1 | Enter access token to join HQ | `availableHqsProvider` |
| HQ Signup (`/signup/hq`) | L0 | Register new company | `create_supplier_hq` RPC |
| Dashboard | All | KPI cards + activity feed | `dashboardKpisProvider`, `activityFeedProvider` |
| Orders | All | Real-time order list, filter by status/airport/search, detail drawer | `filteredOrdersProvider`, `selectedOrderProvider` |
| Analytics | L0 only | Revenue over time, by airport, fuel breakdown | `ordersProvider`, `analyticsDateRangeProvider` |
| Airports | L0 only | Manage operating airports, fuel types, pricing | `airportsProvider`, `allGlobalAirportsProvider` |
| Notifications | All | Notification feed with mark-read | `notificationsProvider` |
| Settings | All (L0 sees more) | Profile, org settings, token management, agent list | `orgProfileProvider`, `hqAgentsProvider`, `getHqTokenInfo` |

---

## Enterprise-Grade Work Plan

The following tracks what must be true for this to be production-ready. Use this as a development checklist — implement in order where dependencies exist.

### Layer 1: Data Integrity and Security
- [ ] All Supabase RLS policies verified: pilots only see their own orders; suppliers only see their HQ's orders; service role never used client-side
- [ ] `order_status_history` triggers fire on every `fuel_requests` status update (DB trigger, not app-level)
- [ ] All order state transitions are idempotent (writing the same status twice must be a no-op, not an error)
- [ ] Payment server webhook handler is idempotent (TrustAp may deliver the same event more than once)
- [ ] `suppliers_at_airport.price_per_litre_gbp` change does not retroactively alter existing orders (price locked at request creation time)
- [ ] Agent suspension (`is_active = false`) enforced by RLS: suspended agents cannot read or write

### Layer 2: Payment Reliability
- [ ] Payment server handles TrustAp webhook delivery failures (retry / reconciliation sweep)
- [ ] Stale order sweep correctly cancels `payment_pending` orders and triggers pilot refund path
- [ ] Payment server health endpoint for monitoring
- [ ] Webhook signature verification (`TRUSTAP_WEBHOOK_SECRET`) always enabled in production
- [ ] All payment errors surfaced to pilot with actionable copy (not generic "error")

### Layer 3: Real-Time and Performance
- [ ] Supabase Realtime subscriptions cleaned up on logout (no stale listeners)
- [ ] Supplier orders stream scoped to `v_supplier_orders` (enforced isolation)
- [ ] Dashboard KPIs derived from in-memory order stream (zero extra DB round-trips)
- [ ] Notifications badge count updates in real-time without polling

### Layer 4: Supplier Onboarding and Token Management
- [ ] Access token rotation invalidates in-flight L1 signups gracefully
- [ ] Token expiry (8-hour TTL) shown clearly in Settings with time remaining
- [ ] L0 can see which agents are active/suspended and when they last logged in
- [ ] L1 agent suspended → shown appropriate "account suspended" message on next login attempt

### Layer 5: Fuel and Pricing Correctness
- [ ] Fuel type selection filtered to what the selected supplier actually offers at that airport
- [ ] Quantity validated against `minimum_order_litres` and `maximum_order_litres` at request creation
- [ ] Total GBP calculated and displayed before payment confirmation (no surprises)
- [ ] Supplier can update fuel types + price per airport (changes do not affect in-flight orders)
- [ ] SAF orders clearly labelled as SAF throughout the lifecycle (not collapsed into "Jet-A")

### Layer 6: Analytics (Supplier L0)
- [ ] Revenue by date range (7d / 30d / 90d / all time) derived from `completed` orders
- [ ] Volume (litres) delivered per airport
- [ ] Orders by fuel type (Jet-A vs Avgas vs SAF split)
- [ ] Average order value and average fulfilment time
- [ ] These are read-only aggregations — never write to analytics tables from the app

### Layer 7: Notifications
- [ ] Supplier receives push/in-app notification on every new `supplier_notified` order
- [ ] Pilot receives in-app notification on: accepted, rejected, in_progress, completed, info_requested
- [ ] `is_read` flag updated immediately on tap, not on screen open
- [ ] Mark-all-read scoped to the current user only

### Layer 8: Error Handling and Resilience
- [ ] All `FutureProvider` and `StreamProvider` errors surfaced with retry affordance in UI
- [ ] No generic "Something went wrong" — errors distinguish: network, auth, server, validation
- [ ] Payment server startup guard: refuse to start in production with missing secrets
- [ ] Flutter app gracefully handles Supabase unavailability (offline state shown, not crash)

### Layer 9: Production Deployment
- [ ] Payment server deployed as Docker container (Dockerfile + docker-compose.yml present)
- [ ] Supplier app built for web with `--dart-define` (no `.env` in production)
- [ ] Pilot app built for iOS and Android with release signing
- [ ] All secrets stored in environment, never in code or `.env` committed to git
- [ ] Supabase production project separate from staging project

---

## Rules for Claude

1. **Never write payment state transitions in Flutter apps.** `payment_pending`, `payment_held`, `supplier_notified` transitions belong exclusively in the payment server.

2. **Always use `v_supplier_orders` in the supplier app.** Never query `fuel_requests` directly from the supplier app — it bypasses supplier isolation.

3. **Gate L0-only features with `isHQUserProvider`.** Access control must be at two layers: Supabase RLS/RPC (server) and `isHQUserProvider` (UI). Both must be enforced — not just one.

4. **Never expose `SUPABASE_SERVICE_ROLE_KEY` client-side.** It belongs only in the payment server environment. The Flutter apps use `SUPABASE_ANON_KEY` only.

5. **Fuel types are safety-critical.** Always route fuel type strings through `_parseFuelType()`. Never compare raw strings against fuel type labels. When adding new fuel type support, update the parser first.

6. **Prices lock at order creation time.** When a pilot submits a request, `price_per_litre_gbp` is copied from `suppliers_at_airport` into `fuel_requests`. Subsequent supplier price updates must not touch existing orders.

7. **Use design system tokens.** No `Color(0xFF...)`, no hardcoded hex strings, no raw `TextStyle(fontSize: 14)`. Use the established tokens in each app's design system.

8. **Use `conda run -n box` for all Python work.** Never use system Python in this repo.

9. **Schema changes go in `unified_schema.sql` first**, then are deployed to Supabase manually via the SQL editor. The file must remain idempotent.

10. **Order status transitions must be logged.** Every status change must produce a row in `order_status_history`. This is an audit requirement. If adding new status transitions, ensure the trigger covers them.

11. **New commits only — never amend.** `git commit`, not `git commit --amend`.

<!-- code-review-graph MCP tools -->
## MCP Tools: code-review-graph

**IMPORTANT: This project has a knowledge graph. ALWAYS use the
code-review-graph MCP tools BEFORE using Grep/Glob/Read to explore
the codebase.** The graph is faster, cheaper (fewer tokens), and gives
you structural context (callers, dependents, test coverage) that file
scanning cannot.

### When to use graph tools FIRST

- **Exploring code**: `semantic_search_nodes` or `query_graph` instead of Grep
- **Understanding impact**: `get_impact_radius` instead of manually tracing imports
- **Code review**: `detect_changes` + `get_review_context` instead of reading entire files
- **Finding relationships**: `query_graph` with callers_of/callees_of/imports_of/tests_for
- **Architecture questions**: `get_architecture_overview` + `list_communities`

Fall back to Grep/Glob/Read **only** when the graph doesn't cover what you need.

### Key Tools

| Tool | Use when |
|------|----------|
| `detect_changes` | Reviewing code changes — gives risk-scored analysis |
| `get_review_context` | Need source snippets for review — token-efficient |
| `get_impact_radius` | Understanding blast radius of a change |
| `get_affected_flows` | Finding which execution paths are impacted |
| `query_graph` | Tracing callers, callees, imports, tests, dependencies |
| `semantic_search_nodes` | Finding functions/classes by name or keyword |
| `get_architecture_overview` | Understanding high-level codebase structure |
| `refactor_tool` | Planning renames, finding dead code |

### Workflow

1. The graph auto-updates on file changes (via hooks).
2. Use `detect_changes` for code review.
3. Use `get_affected_flows` to understand impact.
4. Use `query_graph` pattern="tests_for" to check coverage.
