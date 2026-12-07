# Guest Marketing Home Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Non-members who open the LOG Fitness app see a bilingual guest home (prices, hours, programs, reviews, contact) fed from lordofgyms.com and can book a visit that lands in the console's visitor list; members log in as before.

**Architecture:** `logfitness_web` publishes a static bilingual JSON feed generated from its existing fact files. `logfitness_saas` adds a `visit-request` Edge Function over two service-role RPCs, visitor `source`/`arrived_at` columns, SMS exclusions and console surfacing. The Flutter app routes signed-out users to `/welcome`, reads the feed through a cached repository with a bundled fallback, and posts bookings to the Edge Function.

**Tech Stack:** Next.js 16 (web + console), Supabase Postgres + Deno Edge Functions (applied via Supabase MCP, mirrored to `supabase/migrations`), Flutter 3.38 / Riverpod 3 / go_router 17.

**Spec:** `docs/superpowers/specs/2026-12-07-guest-marketing-home-design.md`

## Global Constraints

- One branch: LOG Fitness org `597b0fd6-263a-43c9-8c80-2c64e1b18591`, slug `lord-of-gyms-fitness-b1b886`, branch Hetauda `99040a59-a6bb-4fcb-aa1c-274b9c2e3072`.
- Every human-readable feed string is `{ "en": string, "ne": string }`; a missing/empty `ne` fails the web build.
- App: every UI string in both `lib/l10n/app_en.arb` and `app_ne.arb`; no `supabase.from(...)` writes; only repositories touch the network.
- Visitor phone: exactly 10 digits, starting `9` (Nepali mobile).
- Bookable days: org-today … org-today + 14, excluding Saturday (weekly closed day) and `org_holidays`; same-day refused after closing time 21:15 Asia/Kathmandu.
- App bookings (`source = 'app'`, `arrived_at is null`) receive **no** SMS: not welcome, not follow-ups, not announcements.
- New public functions: `revoke execute ... from public, anon, authenticated`; grant to `service_role` only. Staff RPC `mark_visitor_arrived`: revoke from `public, anon`, grant `authenticated`.
- Caps: 5 POSTs per IP per hour in the Edge Function; 30 app bookings per org per rolling hour in Postgres; dedupe one `source='app' and status='new'` row per phone per 24 h (repeat returns ok, no new row).
- The endpoint never reveals whether the phone matches a member or earlier visitor.
- Nepali copy is written and double-checked by Claude (owner decision); no owner review step.
- App version for release: `1.1.0` (build number read from App Store Connect at release time).

## Review Focus

1. Cold start with a stored member session must not flash `/welcome` before the principal resolves — splash holds until `PrincipalLoading` ends (router test).
2. First launch offline (no cache, no network) must still render the guest home from the bundled snapshot (repository test).
3. Feed with a higher `schemaVersion` or malformed JSON must not replace a good cache (repository test).
4. Double-tap / resubmit of the same booking must not create two visitor rows (SQL gate dedupe case).
5. A booking for a Saturday, a holiday, a past day, or today after 21:15 is refused server-side even if the app offered it (SQL gate cases).

---

## Part A — `logfitness_web`

### Task 1: Bilingual app content feed

**Files:**
- Create: `src/lib/app-content.ts`
- Create: `src/app/app/content.json/route.ts`

**Interfaces:**
- Produces: `GET https://lordofgyms.com/app/content.json` →
```ts
type L = { en: string; ne: string };
type Feed = {
  schemaVersion: 1; generatedAt: string;
  gym: { name: L; tagline: L; phoneE164: string; phoneDisplay: string; whatsappHref: string;
         landlineE164: string; landlineDisplay: string; address: L; mapsHref: string;
         hours: { days: number[] /* 0=Sun..6=Sat */; opens: "05:00"; closes: "21:15"; display: L; closedDisplay: L };
         instagramHref: string; tiktokHref: string; reviewsHref: string; websiteHref: string };
  pricing: { tiers: Tier[]; training: Tier[]; trainingNote: L; fees: { label: L; amount: number; note: L }[]; footnote: L };
  programs: { id: "strength"|"cardio"|"zumba"|"dance"; name: L; body: L }[];
  shop: { name: L; note: L }[];
  reviews: { quote: string; author: string; rating: number }[];
  images: string[];
};
type Tier = { id: string; name: L; summary: L; focus?: L[];
  plans: { months: number; term: L; total: number; original?: number; perMonth?: number; save?: L; best?: boolean }[] };
```
Amounts are whole rupees (the website's unit); the app converts to paisa once at parse time.

- [ ] **Step 1:** In `app-content.ts` export `buildAppFeed(): Feed` that maps `siteConfig`, `membershipTiers`, `trainingPackages`, `fees`, `testimonials` and the four program/shop entries into the shape above, taking English from those sources and Nepali from maps in the same file (tier names/summaries keyed by tier id, terms keyed by months, `"12% off"` → `"१२% छुट"` pattern, programs, shop, hours, address `"कपुर कम्प्लेक्स, चौथो तल्ला, हेटौँडा"`). Parse month count from `term` (`"3 Months"` → 3). Fee amounts parsed from `"Rs 500"` to `500`.
- [ ] **Step 2:** Export `assertBilingual(value: unknown, path = "$"): void` that walks the object and throws `Error(\`Missing Nepali at ${path}\`)` for any `{en, ne}` pair with an empty `ne`.
- [ ] **Step 3:** Route `route.ts`: `export const dynamic = "force-static"`; `GET` builds the feed, calls `assertBilingual`, returns `Response.json(feed, { headers: { "Cache-Control": "public, s-maxage=300, stale-while-revalidate=86400" } })`.
- [ ] **Step 4:** Temporarily blank one `ne` value, run `npm run build` → expect failure mentioning `Missing Nepali at`; restore.
- [ ] **Step 5:** `npm run lint && npx tsc --noEmit && npm run build` → clean. Serve with `npx next start -p 3917`, `curl -s localhost:3917/app/content.json | python3 -m json.tool | head -80` → 4 tiers incl. `dance` and `dance-gym`, Gym + Cardio 3 months `total: 7920`.
- [ ] **Step 6:** Nepali double-check: re-read every `ne` string independently against its `en` for meaning, register (polite, gym-marketing), Devanagari numerals used consistently for terms/discounts, and fix anything off.
- [ ] **Step 7:** Commit on branch `feat/app-content-feed`, open PR, merge after Vercel check passes; confirm `https://lordofgyms.com/app/content.json` serves.

## Part B — `logfitness_saas` (DB via Supabase MCP, mirrored to `supabase/migrations/`)

### Task 2: Visitor source/arrival, SMS exclusions, public booking RPCs

**Files:**
- Create: `supabase/migrations/20261207100000_visit_requests.sql`
- Create: `supabase/tests/visit_requests.sql`

**Interfaces:**
- Produces:
  - `visitors.source text not null default 'desk' check (source in ('desk','app'))`, `visitors.arrived_at timestamptz null`; index `(org_id, source, status)`.
  - `public_visit_days(p_org_slug text) returns jsonb` → `{"result":"ok","days":["2026-12-08",...],"branch":"Hetauda"}` or `{"result":"invalid"}`. Service role only.
  - `public_visit_request(p_org_slug text, p_full_name text, p_phone text, p_visit_on date, p_interest text default null, p_note text default null) returns jsonb` → `{"result":"ok","visit_on":"YYYY-MM-DD"}` | `{"result":"invalid"}` | `{"result":"rate_limited"}`. Service role only.
  - `mark_visitor_arrived(p_visitor_id uuid) returns void` — desk and up, branch-scoped like other visitor RPCs; sets `arrived_at = now()`, `visited_on = org_today`, `status = 'contacted'` when `new`; then fires the welcome via the same path as an on-the-day insert (call a shared helper extracted from `enqueue_visitor_welcome`).
  - Modified: `enqueue_visitor_welcome` returns early when `new.source = 'app' and new.arrived_at is null`; `enqueue_visitor_follow_ups` and `announcement_audience` exclude `source = 'app' and arrived_at is null`.

- [ ] **Step 1: Write the SQL gate** in the style of `supabase/tests/public_balance.sql` (seeded throwaway orgs, `do $$` block, assertions raise). Cases:
  - `public_visit_days`: excludes Saturdays and a seeded `org_holidays` date; first day is org-today (or tomorrow when org-local time ≥ 21:15); 15-day window max.
  - `public_visit_request` ok → one `visitors` row: `kind='enquiry'`, `source='app'`, `status='new'`, `visited_on=p_visit_on`, `created_by is null`, `note` contains interest and note, `branch_id` = org's single active branch.
  - Repeat same phone within 24 h → `ok`, still one row.
  - Saturday / holiday / yesterday / +15 days / name blank or > 120 chars / phone `98123` / phone `8812345678` → `invalid`, no row.
  - 31st app booking in an hour (distinct phones) → `rate_limited`.
  - Phone equal to an existing member's phone → `ok`, identical response keys to a stranger's.
  - With an enabled `visitor_welcome` rule + active provider: app booking for today enqueues **no** `notification_messages`; `mark_visitor_arrived` then enqueues exactly one welcome; a desk-created visitor today still enqueues one (regression).
  - `announcement_audience(... 'visitors' ...)` omits an un-arrived app booking and includes it after arrival.
  - Grants: `has_function_privilege('anon'|'authenticated', 'public_visit_request(...)', 'execute')` false; `mark_visitor_arrived` not executable by `anon`.
  - Cross-org: slug of org B never creates a row in org A.
- [ ] **Step 2:** Run the gate via MCP using the `zz_test_x()` + `ZZ_PASSED_ROLLBACK` trick → fails (functions missing).
- [ ] **Step 3:** Write the migration (columns, helper `send_visitor_welcome(v public.visitors)`, trigger/follow-up/audience changes, three functions, grants). Apply with MCP `apply_migration` name `visit_requests`; save identical SQL to the migration file.
- [ ] **Step 4:** Re-run the gate → `ZZ_PASSED_ROLLBACK`. Run `get_advisors(security)` → no new findings for these functions.
- [ ] **Step 5:** Commit on branch `feat/visit-requests` (migration + test).

### Task 3: `visit-request` Edge Function

**Files:**
- Create: `supabase/functions/visit-request/index.ts`, `supabase/functions/visit-request/deno.json`

**Interfaces:**
- Consumes: Task 2 RPCs.
- Produces: `GET /functions/v1/visit-request?org=<slug>` → body of `public_visit_days`; `POST /functions/v1/visit-request` JSON `{org_slug, full_name, phone, visit_on, interest?, note?}` → body of `public_visit_request`. HTTP 200 for every business result; 429 with `{"result":"rate_limited"}` when the per-IP window trips; 400 `{"result":"invalid"}` for malformed JSON; 405 with `Allow: GET, POST, OPTIONS`.

- [ ] **Step 1:** Copy the structure of `public-balance/index.ts` (client IP = last `x-forwarded-for` hop, in-memory sliding window, `adminClient()`, JSON helper). Window: 5 POSTs / IP / hour; GETs 60 / IP / hour. Strip to string, trim, cap `note` at 200 chars before the RPC. Never log body fields.
- [ ] **Step 2:** Deploy with MCP `deploy_edge_function` (`verify_jwt: false`).
- [ ] **Step 3:** Smoke: `curl -s "$URL/functions/v1/visit-request?org=lord-of-gyms-fitness-b1b886" -H "apikey: $KEY"` → `result: ok` with days, no Saturday. POST with a bad phone → `{"result":"invalid"}`. (No live successful POST against the real org; the SQL gate covers it.)
- [ ] **Step 4:** Commit to `feat/visit-requests`.

### Task 4: Console surfacing

**Files:**
- Modify: `lib/db/visitors.ts`, `components/visitors/visitors-table.tsx`, `components/visitors/visitor-row-actions.tsx`, `components/visitors/visitor-filters.tsx`, `app/(app)/visitors/actions.ts`, `components/app/nav-items.ts`, `components/app/app-sidebar.tsx`, `lib/types/database.ts` (hand-patch: `source`, `arrived_at`, `mark_visitor_arrived`)

**Interfaces:**
- Consumes: Task 2 columns and `mark_visitor_arrived`.
- Produces: sidebar `badgeKey: 'visitRequests'` = count of `source='app' and status='new'` in the staff's branches.

- [ ] **Step 1:** Visitor list query selects `source, arrived_at`; table shows an "App" badge and, for un-arrived app rows, "Wants to visit {date}" instead of "Visited {date}"; filter option "From app". Sort upcoming app bookings by `visited_on` ascending under the "From app" filter.
- [ ] **Step 2:** Row action "Arrived" (only on `source='app' and arrived_at is null`) → server action calling `mark_visitor_arrived`, `revalidatePath('/visitors')`.
- [ ] **Step 3:** Match hint: for app rows, look up members by normalised phone in the same org (staff RLS already allows) and show "Matches member {member_code}"; earlier visitor rows with the same phone show "Visited before".
- [ ] **Step 4:** Sidebar badge `visitRequests` wired like `renewalRequests`.
- [ ] **Step 5:** `npx tsc --noEmit && npm run lint && npm run build` → clean. Commit to `feat/visit-requests`; open PR; merge after checks.

## Part C — `logfitness_membership_flutter`

### Task 5: Scope docs + guest routing

**Files:**
- Modify: `CLAUDE.md` (remove "marketing" from v1 exclusions; add one paragraph: guest home + visit booking, content from lordofgyms.com feed), `PLANNING.md`, `TASKS.md` (new phase "Guest marketing home" with this plan's tasks)
- Modify: `lib/app/router.dart`, `lib/features/auth/login_screen.dart`
- Test: `test/app/router_test.dart`

**Interfaces:**
- Produces: `AppRoutes.welcome = '/welcome'`, `AppRoutes.bookVisit = '/welcome/book'`, `AppRoutes.visitBooked = '/welcome/booked'`; all three plus `/login` in `_preAuthPaths`.

- [ ] **Step 1: Tests** in `router_test.dart`: `redirectFor(SignedOut(), '/home') == '/welcome'`; `redirectFor(SignedOut(), '/login') == null`; `redirectFor(SignedOut(), '/welcome/book') == null`; `redirectFor(PrincipalLoading(), '/welcome') == '/splash'`; member on `/welcome` → `/home`. Update any existing test expecting `/login` for `SignedOut`.
- [ ] **Step 2:** Run `flutter test test/app/router_test.dart` → new cases fail.
- [ ] **Step 3:** Change `redirectFor` (`SignedOut()` → `go(AppRoutes.welcome)` unless location is already a pre-auth path), add routes (placeholder screens until Tasks 7–8), add a back/close button on `LoginScreen` that goes to `/welcome`.
- [ ] **Step 4:** Tests pass; `flutter analyze` clean. Commit.

### Task 6: Marketing content model + repository

**Files:**
- Create: `lib/data/marketing/marketing_content.dart`, `lib/data/marketing/marketing_content_repository.dart`
- Create: `assets/marketing/content.json` (copy of live feed), add `assets/marketing/` to `pubspec.yaml` `flutter: assets:`
- Test: `test/data/marketing/marketing_content_test.dart`, `test/data/marketing/marketing_content_repository_test.dart`

**Interfaces:**
- Produces:
  - `class Bilingual { final String en, ne; String of(String languageCode); }`
  - `class MarketingContent` (immutable, hand-written `fromJson` — this is not a Supabase schema model) mirroring the Task 1 feed; plan amounts stored as `int` paisa (`rupees * 100`).
  - `MarketingContent? parseMarketingContent(Object? json)` → null when malformed or `schemaVersion != 1`.
  - `abstract interface class MarketingContentRepository { MarketingContent get current; Stream<MarketingContent> watch(); Future<void> refresh(); }`
  - `final marketingContentProvider` (Riverpod) exposing the current content and refreshing once per app start.
  - Feed URL constant `kMarketingFeedUrl = 'https://lordofgyms.com/app/content.json'`.
- [ ] **Step 1: Tests:** parse of the bundled asset succeeds and has 4 tiers, Gym + Cardio 3 months `totalPaisa == 792000`; `parseMarketingContent({'schemaVersion': 2, ...})` → null; malformed → null; repository with no cache + failing fetch → `current` is the bundled snapshot; with a cached good feed + fetch returning garbage → `current` stays the cached one; successful fetch → cache written and `watch()` emits the new content.
- [ ] **Step 2:** Run → fail.
- [ ] **Step 3:** Implement. Fetch with `dart:io` `HttpClient` behind an injectable `Future<String> Function(Uri)` (tests pass a fake), 10 s timeout. Cache the raw JSON string in `shared_preferences` key `marketing_feed_v1`. Load order: cache → bundle; then background refresh.
- [ ] **Step 4:** Tests pass; analyze clean. Commit.

### Task 7: Guest home screen

**Files:**
- Create: `lib/features/welcome/welcome_screen.dart`, `lib/features/welcome/sections/` (`hero_section.dart`, `plans_section.dart`, `programs_section.dart`, `shop_section.dart`, `reviews_section.dart`, `visit_us_section.dart`), `lib/features/welcome/open_now.dart`, `lib/features/welcome/language_toggle.dart`
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_ne.arb`, `lib/app/router.dart`
- Test: `test/features/welcome/open_now_test.dart`, `test/features/welcome/welcome_screen_test.dart`

**Interfaces:**
- Consumes: `marketingContentProvider`, `localeProvider`, `AppRoutes.*`.
- Produces: `OpenState openStateAt(DateTime utcNow, Hours hours)` → `OpenState.open(closesAt)` | `OpenState.closed(opensNext)`; Asia/Kathmandu = UTC+05:45 fixed.

- [ ] **Step 1: Tests:** `openStateAt` — Sunday 04:59 NPT closed, 05:00 open, 21:14 open, 21:15 closed, Saturday 10:00 closed with next opening Sunday 05:00. Widget test (fake repository with bundled content): shows "Log in" button, "Book a visit" button, four tier names, Gym + Cardio 3-month price "Rs 7,920" after selecting 3 months; tapping the language toggle switches a tier name to its Nepali text; tapping "Log in" navigates to `/login`.
- [ ] **Step 2:** Run → fail.
- [ ] **Step 3:** Implement per spec §2: app bar (LOG mark, `LanguageToggle` EN | ने bound to `localeProvider.set`, Log in), sections in order hero → plans → programs → shop → reviews → visit us, sticky bottom bar (Book a visit primary, Call `tel:`, WhatsApp via `url_launcher` external app). Plans: per-tier card with 1/3/6/12 segmented selector; struck original, per-month, save badge, "Best value"; PT below with `trainingNote`; fees row; footnote. Prices formatted with the existing money formatter from paisa. Feed text via `Bilingual.of(locale)`; chrome text via l10n (new keys, EN + NE together).
- [ ] **Step 4:** Tests pass; `flutter analyze` clean; l10n parity test passes. Commit.

### Task 8: Book a visit

**Files:**
- Create: `lib/data/visit/visit_repository.dart`, `lib/features/welcome/book_visit_screen.dart`, `lib/features/welcome/visit_booked_screen.dart`
- Modify: arb files, `lib/app/router.dart`
- Test: `test/data/visit/visit_repository_test.dart`, `test/features/welcome/book_visit_screen_test.dart`

**Interfaces:**
- Consumes: Task 3 endpoint (`functions.invoke('visit-request', method: HttpMethod.get, queryParameters: {'org': SupabaseConfig.orgSlug})` and POST).
- Produces: `sealed class VisitDaysResult` (`VisitDaysOk(List<DateTime> days)`, `VisitDaysFailed(AppFailure)`); `sealed class VisitRequestResult` (`VisitRequested(DateTime visitOn)`, `VisitInvalid`, `VisitRateLimited`, `VisitFailed(AppFailure)`); `VisitRequestResult mapVisitResponse(int? status, Object? body)`; `bool isValidNepaliMobile(String)`.
- [ ] **Step 1: Tests:** `mapVisitResponse` ok/invalid/rate_limited/429/JSON-string body/garbage → failed; `isValidNepaliMobile('9812345678')` true, `'981234567'`, `'8812345678'`, `'98123456789'` false. Widget: submit disabled until name + valid phone + day chosen; only days from the fake repository are selectable; success navigates to `/welcome/booked` showing the chosen day; rate-limited shows the "try again later" message; tapping submit twice sends one request.
- [ ] **Step 2:** Run → fail.
- [ ] **Step 3:** Implement. Day picker: chips for the first 7 returned days (Today/Tomorrow labels, then weekday + date), "More days" opens a list of the rest. Interest dropdown from feed tier names (stored as English name). Note ≤ 200 chars. After success, store `visit_booked_on` in shared_preferences and show a small "You're booked for {day}" banner on the guest home until that day passes.
- [ ] **Step 4:** Tests pass; analyze clean. Commit.

### Task 9: Nepali pass, full verification, release build

- [ ] **Step 1:** Nepali double-check: read every new `ne` arb value and the feed's `ne` values side by side with English; fix meaning/register/numerals. `flutter test test/l10n_parity_test.dart` passes.
- [ ] **Step 2:** Refresh `assets/marketing/content.json` from the live feed.
- [ ] **Step 3:** `flutter analyze` → no issues; `flutter test` → all pass.
- [ ] **Step 4:** Run on the iPhone simulator with `--dart-define-from-file=env/local.json`: signed out → guest home renders, language toggles, plans switch terms, Book a visit loads days; Log in with the demo member works and lands on Home; sign out returns to guest home. Screenshot each.
- [ ] **Step 5:** Bump `pubspec.yaml` to `1.1.0+<ASC build + 1>`; merge app PR; `flutter build ipa --release --dart-define-from-file=env/local.json --export-options-plist=ios/ExportOptions.plist`; verify `supabase.co` string present in the binary; upload to TestFlight with the ASC key (see memory `gym-tross-ios-release` for the commands; member app id `6832487768`).
- [ ] **Step 6:** Stop and report to the owner before creating the 1.1 App Store version / submitting for review (listing rename + new screenshots go with that submission).
