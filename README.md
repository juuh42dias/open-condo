# OpenCondo — Progressive Web App for Condominium Management

A comprehensive Ruby on Rails application for managing residential condominium complexes. OpenCondo is installable as a Progressive Web App (PWA), works offline for previously visited pages, supports live in-app notifications, and covers the day-to-day operations of condo associations and property managers.

## ✨ Features

### 📱 Progressive Web App

- **Installable** — Web App Manifest with 192/512/maskable icons, theme colors, app shortcuts (New request, Visitors, Payments, Notices) and standalone display.
- **Offline support** — versioned service worker with network-first page caching, stale-while-revalidate static assets, a branded `offline.html` fallback, and automatic cache clearing on sign-out.
- **Install experience** — custom install button in the account menu/sidebar for Chromium browsers plus an iOS "Add to Home Screen" guide.
- **Update flow** — detects waiting service workers and surfaces a non-intrusive "Refresh" toast.
- **Connectivity UX** — online/offline banner and topbar status chip; safe-area handling for notched devices; mobile bottom navigation.
- **Notifications** — live notification bell powered by Turbo Streams over Action Cable (Solid Cable in production), a JSON polling fallback for the PWA, optional browser notifications, and Web Push-ready service worker handlers.

### 🏢 Core Modules

- **Authentication & roles** — Devise 5 with Admin, Manager, Owner and Resident roles.
- **Buildings & units** — multi-building support, unit inventory, occupancy and specifications.
- **Owners & residents** — ownership percentages and resident assignments.
- **Dashboard** — role-aware overview with metrics, requests, events, visitors, parcels, violations, polls, charges and bookings.
- **Maintenance requests** — categories, priorities, status workflow, staff assignments, vendors, estimated/actual costs, and a resident/staff conversation thread with internal staff notes.
- **Notices** — priority announcements with scheduling (future notices are published via Active Job) and expiration.
- **Common areas & reservations** — facility management, availability checks, pricing and approval workflow.
- **Visitors** — registration, approval, check-in/check-out and host notifications.
- **Packages** — concierge parcel log with notify/pickup/return workflow.
- **Violations** — rule violation tracking with acknowledge/resolve/dismiss and fine-to-payment conversion.
- **Polls** — surveys and e-voting with one-vote-per-user enforcement and live results.
- **Payments** — dues and charges with monthly fee generation, overdue sweep, late fees and collection metrics.

### 🌎 Localization (i18n)

- **English (US)** (`en-US`, default), **Português (Brasil)** (`pt-BR`) and **Español** (`es`).
- Language switcher on the sign-in screen and in the account menu (topbar); choice is persisted in the session and in `users.locale`.
- Signed-out visitors are automatically matched from the browser's `Accept-Language` header.
- Localized UI, navigation, forms, validation messages (via `rails-i18n`), dates/times, currency formatting, flash messages, email templates, in-app notifications (delivered in each recipient's preferred language), CSV export headers and the offline PWA page.
- Locale files live in `config/locales/` (`*.yml` core + `*.views.yml` screens) with a test enforcing key parity across all three languages.

### 🚀 Community & Operations (new)

- **Notification center** — unread badge, mark read/mark all read, live prepend via Turbo Streams, JSON feed (`/notifications/feed.json`), and browser notifications.
- **Document library** — bylaws, meeting minutes, financials, forms and policies with building scoping, categories, scheduling, search, uploaded files (Active Storage) or external links.
- **Community events** — categories, location, capacity, RSVP (Going / Maybe / Can't go), attendee list, and `.ics` exports for individual events or the full calendar.
- **Community board** — discussions, questions, recommendations, classifieds, giveaways and lost & found with comments, search, filters, pinning and staff moderation.
- **Parking & vehicles** — per-unit vehicle registry, normalized license plates, parking spot assignment, permit approval/rejection and expiry tracking.
- **Expenses** — vendor bills and operating costs by building/category with paid/pending tracking and CSV export.
- **Reports & insights** — staff dashboard with income vs expenses (last 6 months), net operating income, collection/occupancy rates, operations metrics, breakdowns and CSV exports for payments, expenses, units and maintenance.
- **Recurring housekeeping** — `DailyMaintenanceJob` (Solid Queue recurring schedule) sweeps overdue charges, expires permit approvals, closes ended polls and prunes old read notifications.

## 👥 User Roles

### Admin
Full system access, user management, building setup, financial oversight, expenses/reports, and system configuration.

### Manager (staff)
Day-to-day operations: maintenance workflow & assignments, common areas, visitors, packages, violations, polls, events, documents, expenses and reports.

### Owner
View owned units, submit and follow maintenance requests, access building documents/events/board, manage residents, and review financial charges for owned units.

### Resident
View unit information, submit maintenance requests, book common areas, view notices/events/documents, register visitors and vehicles, join the community board, vote in polls and pay dues.

## 🧱 Technical Stack (Rails 8.1)

- **Ruby** 4.0.10
- **Rails** 8.1.4.1 (`config.load_defaults 8.1`)
- **Database** PostgreSQL with Rails 8 multi-database production setup
- **Asset pipeline** Propshaft (fingerprinted CSS/JS, no Node build required)
- **JavaScript** Hotwire — Turbo 8 (Drive, Frames, Streams), Stimulus, import maps
- **Background jobs** Active Job + Solid Queue (`bin/jobs` or `SOLID_QUEUE_IN_PUMA=true`)
- **Caching** Solid Cache in production
- **Action Cable** Solid Cable in production (async in development, test in tests)
- **File uploads** Active Storage with local disk service
- **Authentication** Devise 5
- **Localization** Rails I18n + `rails-i18n` (en-US, pt-BR, es)
- **UI** ERB templates with a custom design system, mobile-first navigation, safe-area support
- **Deployment** Docker + Kamal
- **Testing** Rails Minitest integration/model/job tests
- **Code Quality** RuboCop, Brakeman, bundler-audit

Rails 8 features used throughout: `Current` attributes, model `normalizes`, `has_one_attached`, Action Cable connections authenticated through Warden/Devise, controller `rate_limit` on the notification feed, Solid Queue recurring jobs, Solid Cache, Solid Cable, Action Mailer URL defaults, and multi-database production configuration.

## 🚀 Getting Started

### Prerequisites

- Ruby 4.0.10 (see `.ruby-version`)
- PostgreSQL 14+
- Bundler 4

### Installation

1. **Clone the repository**

   ```bash
   git clone <repository-url>
   cd open_condo
   ```

2. **Install dependencies**

   ```bash
   bundle install
   ```

3. **Configure the database**

   ```bash
   cp config/database.yml.sample config/database.yml
   # Adjust PGUSER / PGHOST / password if needed, or use .env variables.
   ```

   `.env.sample` documents the supported variables (`PGHOST`, `PGUSER`, etc.).

4. **Create and prepare databases**

   ```bash
   bin/rails db:prepare
   bin/rails db:seed
   ```

   Seeds are idempotent and safe to re-run.

5. **Start the app**

   ```bash
   bin/rails server
   ```

6. **Open the app**

   Visit `http://localhost:3000` and sign in with the seeded accounts:

   | Role | Email | Password |
   |------|-------|----------|
   | Admin | `admin@condo.com` | `password` |
   | Owner | `owner@condo.com` | `password` |
   | Resident | `resident@condo.com` | `password` |

   > The service worker requires `localhost` or HTTPS. Open the account menu and choose **Install OpenCondo app** (Chromium) or use **Share → Add to Home Screen** on iOS.

### Docker Compose (optional)

```bash
docker compose up --build
# App: http://localhost:3000
```

`compose.yaml` includes PostgreSQL, Redis (optional/legacy) and the Rails web service; the app itself uses database-backed Solid Queue/Cache/Cable in production and needs no Redis.

## 🏗️ Architecture Overview

```
Building
├── Units
│   ├── Residents / Ownerships → Owners
│   ├── MaintenanceRequests → MaintenanceComments
│   ├── Payments
│   ├── Packages
│   ├── Violations
│   └── Vehicles (parking permits)
├── CommonAreas → Reservations
├── Notices
├── Polls → PollOptions → Votes
├── Events → EventRsvps
├── BoardPosts → BoardComments
├── Documents
└── Expenses

User
├── Notifications
├── Owner / Resident profiles
├── EventRsvps / BoardPosts / BoardComments
├── MaintenanceRequests (reporter or assigned_to)
└── Role-based access (admin, manager, owner, resident)
```

### Key Modules

- **PWA shell**: `public/manifest.json`, `public/service-worker.js`, `public/offline.html`, `public/icons/*`, `app/javascript/controllers/pwa_controller.js`, `notifications_controller.js`.
- **Notifications**: `Notification` model broadcasts Turbo Streams to `[user, :notifications]`, with JSON feed and read-state endpoints.
- **Documents**: `Document` with Active Storage attachment or external URL, building/community scoping and published scheduling.
- **Events**: `Event` + `EventRsvp` with capacity validation, ICS export (`EventsHelper`) and calendar links.
- **Community board**: `BoardPost` + `BoardComment` with counter cache, pinning/moderation and building-scoped visibility.
- **Parking**: `Vehicle` with `normalizes`, permit status workflow and staff approval.
- **Finance**: `Expense`, payment automation scopes, `ReportsController` (Solid Cache + CSV exports).
- **Jobs**: `NoticePublishedJob` (scheduled notice publication), `DailyMaintenanceJob` (recurring sweep in `config/recurring.yml`).

## 🔧 Development

### Running Tests

```bash
bin/rails test
```

Tests run in a single process by default for deterministic behavior on Ruby 4; set `PARALLEL_WORKERS=4` to opt into parallel workers.

The test suite covers models, jobs, controllers, PWA asset/manifest contracts, live notification behavior, and full-page smoke tests for every staff/resident screen.

### Background Jobs & Recurring Tasks

In development, Active Job uses the `:async` adapter. In production, Solid Queue runs inside Puma when `SOLID_QUEUE_IN_PUMA=true` (set in `config/deploy.yml`), or as a dedicated process with:

```bash
bin/jobs
```

Solid Queue recurring jobs are defined in `config/recurring.yml`.

### Production Database Configuration

`config/database.yml.sample` defines the Rails 8 multi-database production layout:

- `primary` — application data (`open_condo_production`)
- `cache` — Solid Cache (`open_condo_production_cache`)
- `queue` — Solid Queue (`open_condo_production_queue`)
- `cable` — Solid Cable (`open_condo_production_cable`)

`bin/rails db:prepare` creates and loads schemas for all four databases using `db/schema.rb`, `db/cache_schema.rb`, `db/queue_schema.rb` and `db/cable_schema.rb`.

### Asset Pipeline

Propshaft serves fingerprinted assets from `app/assets` and the import-mapped JavaScript modules. No Node.js build is required.

```bash
SECRET_KEY_BASE_DUMMY=1 bin/rails assets:precompile
```

### Console & Database

```bash
bin/rails console
bin/rails db:migrate
bin/rails db:seed
bin/rails zeitwerk:check
```

## 💳 Payments Automation

```bash
bin/rails payments:billing_cycle
```

Or use the staff controls on the Payments page to generate monthly fees, sweep overdue charges and apply late fees.

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Run `bin/rails test`
4. Commit your changes (`git commit -m 'Add amazing feature'`)
5. Push to the branch (`git push origin feature/amazing-feature`)
6. Open a Pull Request

## 📄 License

This project is licensed under the MIT License.

## 🆘 Support

For support and questions, please open an issue in the repository or contact the development team.
