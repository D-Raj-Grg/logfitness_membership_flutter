# Guest marketing home — design

Date: 2026-12-07 · Status: approved by owner 2026-12-07
Repos touched: `logfitness_membership_flutter` (app), `logfitness_web` (content feed), `logfitness_saas` (visit-booking endpoint + console surfacing)

## Intent and why

The LOG Fitness member app is live on the App Store (1.0, build 3). Today a person who is not a member opens it and sees only a login screen — a closed door. The owner wants the app to double as LOG's marketing tool: anyone in Hetauda who installs it should see the gym, its prices and what it offers, and be able to book a visit or contact the gym. Members keep exactly the app they have, behind a **Log in** button.

Success: a non-member can open the app, understand what LOG offers and what it costs, and in a few taps either book a visit (which lands in the front desk's visitor list) or call / WhatsApp the gym. Prices in the app never disagree with the website.

## Decisions already made by the owner

- **One branch only: Hetauda.** No branch picker, no multi-branch model in the guest UI.
- **English ⇄ Nepali switch** visible on the guest screens (not only inside Profile after login).
- **Content source = the website (approach B).** The app reads the gym's facts and rate card from `lordofgyms.com`; one place to change prices.
- **Main call to action = "Book a visit"** (not "free trial": LOG does not promise a free day; the website already says "walk in for a tour").
- **Android comes later.** This work targets the iOS app first; nothing in it may be iOS-only in a way that blocks the later Android build.
- **Front-desk (database) plans are left alone.** The new Dance / Zumba and Dance + Gym plans and the Gym + Cardio 3-month price change are *not* being added to `membership_plans` now. The app's rate card comes from the website, not the database.
- The website rate card was updated to the new printed rate card on 2026-12-07 (web PR #13, live).

## Goals

1. A guest home screen shown whenever no member is signed in, replacing the login screen as the app's front door.
2. Sections: hero (LOG mark, tagline, "open now / closed" from hours), **Plans & prices** (4 tiers + PT + fees, from the website), **What you can train** (strength, cardio, Zumba, dance), **Supplement bar**, **Reviews** (real Google reviews from the website + "read all" link), **Visit us** (address, 4th floor, map link, hours, Saturday closed), **Contact** (Call, WhatsApp, landline, Instagram, TikTok).
3. **Book a visit** flow: name, phone (10-digit Nepali mobile), preferred day (today … +14 days), optional plan interest (tier name from the rate card), optional note → creates a `visitors` row for LOG's Hetauda branch → confirmation screen with the gym's phone/WhatsApp.
4. **Log in** button always reachable on the guest screens (app bar), leading to the existing login screen; the login screen gets a back affordance to the guest home.
5. EN/NE switch on the guest home app bar, sharing the existing `localeProvider` so the choice carries into the member app.
6. Front desk sees app bookings: they appear in the console Visitors list marked as coming from the app, with the requested day visible.
7. Store listing refresh: name "LOG Fitness" (drop "Member"), new screenshots that lead with the guest home, description rewritten for prospects + members. (Requires a new build → App Review.)

## Non-goals

- No online payment, no plan purchase, no sign-up that creates a member. Joining still happens at the front desk.
- No branch picker / multi-gym.
- No push notifications to guests (Firebase is not set up; separate project).
- No referral programme (good follow-up, not in this scope).
- No admin UI for marketing content — the website code (`site.ts`, `pricing.ts`, the new `app-content`) is the editor.
- No change to member features, login rules, or the PIN model.
- No Android release in this scope.

## Anti-goals (would make this a failure even if it works)

- The app shows a price that differs from the website.
- A guest can read or infer anything about members (names, phones, card numbers, counts) through the new public surfaces.
- The booking endpoint becomes an SMS/spam cannon or a way to flood the visitors list.
- A visitor gets an SMS that says something untrue (e.g. "thanks for visiting today" for a visit they only booked).
- The app shows an empty or broken screen when offline or when the website is down.
- Members get a worse experience (extra taps before their card/QR, or a guest screen flashing on cold start while their session restores).

## Constraints

- **App repo rules (`logfitness_membership_flutter/CLAUDE.md`):** no migrations or table writes from the app; writes go through backend endpoints; every string in both `app_en.arb` and `app_ne.arb`; repositories are the only network layer; money is integer and formatted once at render; models are generated. **CLAUDE.md currently lists "marketing" under v1 exclusions — this design is the explicit owner decision to lift that; update CLAUDE.md, PLANNING.md and TASKS.md accordingly.**
- **Database is owned by `logfitness_saas`:** schema/RPC/Edge Function changes are made there via Supabase MCP and mirrored into migration files (see that repo's workflow).
- **No anon access to tables or RPCs exists today** (only JWT helper functions are anon-executable). Public reads/writes go through an Edge Function using the service role, exactly like `public-balance` (per-IP limit using the last `x-forwarded-for` hop, Postgres-side caps, generic errors, `verify_jwt: false`).
- **Visitors table facts:** `kind` enum is `enquiry | guest`; `visited_on` defaults to org today; `created_by` defaults from the staff JWT (null for service role); `branch_id` is a composite FK. Trigger `visitors_enqueue_welcome` sends the `visitor_welcome` SMS **only when `visited_on` = org today** and the org's rule + provider are active. Daily `enqueue_visitor_follow_ups` also messages visitors.
- **Website facts live in `logfitness_web/src/lib/site.ts` and `src/lib/pricing.ts`**, reviews in `src/lib/reviews.ts`. The site is Next.js on Vercel; `/llms.txt` is already a generated route — the same pattern serves a JSON feed.
- **App Store:** the guest mode must not break App Review's demo login (phone 9811100000 / PIN 482915, member M00115). Apple guideline 4.2 (minimum functionality) is helped, not hurt, by real guest content.

## Approaches considered (content source)

| | A. Bundled in the app | **B. App reads a feed from the website (chosen)** | C. Edit in the console (Supabase) |
|---|---|---|---|
| Price change | needs app release + Apple review | website deploy only | staff edit, no deploy |
| Sources of truth | website + app (drift risk) | one: `pricing.ts` / `site.ts` | website + database (drift risk) |
| Offline | always works | cached copy + bundled snapshot | cached copy |
| Effort | lowest | low–medium | highest (tables, console UI, RLS) |

Chosen: **B**, by the owner. A loses the single source of truth (the website and the printed card already drifted once). C adds a third copy of prices and a whole admin surface for content that changes a few times a year.

## The design

### 1. Content feed (`logfitness_web`)

- New route **`/app/content.json`** (static, regenerated on each deploy) built from `site.ts`, `pricing.ts`, `reviews.ts` and a new **`src/lib/app-content.ts`** that holds the app-only copy.
- Shape (versioned):
  - `schemaVersion: 1`, `generatedAt`
  - `gym`: name, tagline, phone (E.164 + display), WhatsApp URL, landline, address lines (incl. "4th Floor"), maps URL, hours (days, opens, closes, closed-day text), instagram, tiktok, google reviews URL
  - `pricing`: tiers `[ {id, name, summary, plans:[{term, months, total, original?, perMonth?, save?, best?}]} ]`, `training` packages + `requiresMembership` note, `fees`
  - `programs`, `shop` items, `reviews` (verbatim)
- **Bilingual text:** every human-readable string is `{ "en": "...", "ne": "..." }`. English comes from the existing website sources; Nepali lives beside it in `app-content.ts` (and a Nepali map for the rate-card strings such as tier names, summaries, "3 Months", "12% off"). Numbers/prices stay numeric; the app formats them per locale.
- A unit check (script or test) fails the website build if any `ne` value is missing, so the feed can never ship half-translated.
- CORS is irrelevant (native app); set a sane `Cache-Control` (e.g. 5 min s-maxage, stale-while-revalidate).

### 2. App guest experience (`logfitness_membership_flutter`)

- **Routing:** `redirectFor` sends `SignedOut` to a new **`/welcome`** (guest home) instead of `/login`. `/welcome`, `/welcome/book`, `/welcome/booked`, `/login` are all pre-auth paths. While the principal is loading, the splash stays (no guest flash for members on cold start).
- **Guest home**: one scrolling screen with the sections in Goals §2. App bar: LOG mark, **EN | ने** toggle, **Log in** button. Sticky bottom bar: **Book a visit** (primary) + Call + WhatsApp icons.
- **Plans & prices**: tier cards with a segmented term selector (1 / 3 / 6 / 12 months) showing total, struck-through original, per-month and saving badge; "Best value" highlight; PT packages and admission/card fees below; footnote "All prices in NPR".
- **Data layer**: `MarketingContentRepository` fetches the feed; caches the last good copy (shared_preferences or a file); ships a **bundled snapshot** (`assets/marketing/content.json`, refreshed at each app release) for first launch offline. Show cached/bundled immediately, refresh in background; never block the screen on the network. If `schemaVersion` is newer than the app understands, keep using cache/bundle.
- **Open/closed pill** computed in Asia/Kathmandu from the feed's hours.
- **Language**: reuse `localeProvider`; picking a language on the guest home persists and carries into the member app. Feed strings pick `ne` or `en`; app chrome strings go through l10n as usual.
- **Book a visit screen**: name, phone (exactly 10 digits, starts with 9), preferred day chips (Today, Tomorrow, then a date picker up to 14 days; Saturday disabled with "closed" hint), optional tier interest (from feed), optional note (≤ 200 chars). Submit → `visit-request` endpoint. Success → **Booked** screen: "We'll see you on {day}. Front desk may call to confirm." + Call / WhatsApp. Errors: offline, rate-limited ("try again later"), generic.
- No account, no PIN, nothing stored on the device about the guest except an "already booked for {day}" note to avoid duplicate taps.

### 3. Visit-booking endpoint (`logfitness_saas`)

- New Edge Function **`visit-request`** (`verify_jwt: false`), modelled on `public-balance`: POST only, per-IP sliding window (last `x-forwarded-for` hop), body validation, generic error shape, no PII in logs.
- It calls a new **service-role-only** RPC `public_visit_request(p_org_slug, p_full_name, p_phone, p_visit_on, p_interest text, p_note)`:
  - resolves the org by slug and its single active branch (Hetauda);
  - validates name length, phone (normalised with the existing msisdn helper; 10-digit NP mobile), `visit_on` within org-today … +14 days;
  - **dedupe**: one open app booking per phone per org per 24 h (repeat returns the same success without a new row);
  - **caps**: org-wide hourly cap on app bookings (like `renewal_request_org_cap`);
  - inserts `visitors` with `kind = 'enquiry'`, `visited_on = p_visit_on`, a **new `source` value `'app'`** (new column `source text not null default 'desk'` or enum — builder's call), `note` containing the plan interest + note;
  - returns `{result: 'ok', visit_on}` or `{result: 'invalid' | 'rate_limited'}`.
- **SMS rule:** see §6 — app bookings get no SMS of any kind until staff mark them Arrived.
- Grants: function executable by `service_role` only; revoke from `anon`, `authenticated`, `public`. SQL test gate in `supabase/tests/` covering validation, dedupe, cap, branch resolution, welcome-SMS skip, and grants.

### 4. Console surfacing (`logfitness_saas` web console)

- Visitors list: "App" badge on `source = 'app'` rows; upcoming app bookings sorted by requested day; the requested day shown as "Wants to visit {date}".
- Staff alert reusing the renewal-request pattern (sidebar badge + dashboard card for app bookings not yet actioned). Builder may simplify to badge + list filter if the existing alert component does not generalise cheaply.

### 5. Release

- Bump to **1.1** (feature release → next minor, per the project's ASC history convention), build number read from ASC.
- Refresh `assets/marketing/content.json` from the live feed at build time.
- New screenshots led by the guest home and prices; rename listing to "LOG Fitness"; rewrite description/keywords for prospects.
- Keep the App Review demo login note; mention in review notes that guests can browse and book a visit without an account.

### 6. Booking lifecycle (decided after builder review)

- **Status:** reuse the existing visitor statuses. An app booking starts `new`; staff move it to `contacted` once they phone or the person arrives; `converted` / `lost` as today. "Not yet actioned" (console alert) = `source = 'app' and status = 'new'`. Dedupe = an existing `source = 'app'`, `status = 'new'` row for the same phone in the last 24 h. *(Claude's call.)*
- **Arrival:** when the person walks in, staff open their existing app booking and tap **Arrived** (sets `visited_on` = today, status `contacted`) instead of adding a second row. *(Claude's call; console action is part of §4.)*
- **Existing member / earlier visitor phone:** the endpoint always answers exactly the same way and always inserts the booking; the console shows staff a "matches member M00xxx" / "visited before" hint. Nothing about the match ever reaches the guest. *(Claude's call — required by the anti-goals.)*
- **Plan interest:** stored as text in `note` (website tier name), not `interested_plan_id` — the website tiers are deliberately not in `membership_plans`. *(Claude's call.)*
- **Open days:** the endpoint also answers `GET` with the next 14 bookable days for the branch (excluding the weekly closed day and `org_holidays`); the app shows only those; the RPC re-validates on submit. Same-day bookings are refused after closing time. *(Claude's call.)*
- **SMS to app bookers (owner decision, 2026-12-07): no texts until they walk in.** An app booking (`source = 'app'`) that has not been marked **Arrived** is excluded from every automatic or broadcast visitor SMS: the on-insert welcome (`enqueue_visitor_welcome`), the daily follow-ups (`enqueue_visitor_follow_ups`), and visitor-audience announcements (including the console's audience count). Marking **Arrived** records an `arrived_at` timestamp (new nullable column) and from then on the row is an ordinary visitor and gets the usual texts; the welcome fires at that moment if the rule is on. No-shows never receive anything. No booking-confirmation SMS in v1.

## Open items for the owner (non-blocking for the build start)

- **Photos:** there are no real gym photos on the website. The hero and "What you can train" use the existing LOG illustrations until the owner supplies photos; the feed reserves an optional `images` list so adding them later is a website-only change.
- **Nepali copy (owner decision):** Claude writes the Nepali and double-checks it itself (a second, independent pass over every string for meaning, register and natural phrasing); no owner review step before release.

## Left to the builder

- Exact widget composition, animations, and visual polish within the existing app theme (`app/theme.dart`, `brand.dart`).
- Cache mechanism (file vs shared_preferences) and refresh policy details.
- `source` as text vs enum; exact cap numbers (suggest: 5 bookings/IP/hour, 30 app bookings/org/hour).
- Whether the feed is a Next.js route handler or a build-time static file, as long as it is generated from the same sources and a missing `ne` string fails the build.
- Splitting the work into PRs per repo; order: feed → endpoint → app → console → release.
