# TapPark

TapPark is a web-based Campus Parking Management System for Cebu Institute of Technology – University (CIT-U).
Vehicle owners tap their campus ID at the gate, guards verify them and record each vehicle's entry and exit, and
each parking area's available slots update live. Owners can check slot availability before entering, while
administrators manage parking areas, owners, vehicles, and staff accounts, and view the parking history.
(Utilization reports are planned future work.)

## Live site

**Deployment link: https://tappark.onrender.com**
GitHub repository: https://github.com/zoreladreanjava/TapPark-Java-Zorel-G5
Final SRS: [`docs/TapPark-Java-Zorel-G5-SRS.pdf`](docs/TapPark-Java-Zorel-G5-SRS.pdf)

Hosted free on Render, so the site "sleeps" after about 15 minutes without visitors. The first page after that can
take up to a minute to load; after that it is fast.

### Test accounts (test passwords only)

| Role | Username | Password | Start here |
|---|---|---|---|
| Admin | `test_admin` | `TapPark-Test-2026` | Overview, Manage Parking Areas, Owners & Vehicles, Parking History (with Correction log), Manage Staff |
| Guard | `test_guard` | `TapPark-Test-2026` | Gate screen: search `23-1234-567` or `ABC 1234`, then Check in / Check out |
| Owner | `test_owner` | `TapPark-Test-2026` | Parking Availability, My Vehicles, My Parking History |

A second owner, `test_owner2` (same password), owns `XYZ 5678`, which is useful for checking that owners can't see
each other's records. Sample data: Areas A, B and C (capacity 100, 80, 20), three vehicles, and a few parking records.

## Project increments

- **Project Development 1** built the **Account Feature**: registration, login and logout, role-based dashboards,
  user profiles, and staff account management.
- **Project Development 2** built the core feature, **Vehicle Entry & Exit**, as a full vertical slice (see below).
- **Project Development 3** hardened it: fixed the PD2 issues, custom error pages, row locking, more tests.
- **Project Development 4** deployed it on Render with production settings (see "Deployment").

## Core feature: Vehicle Entry & Exit

Guards record each vehicle that enters and leaves campus parking, and every area's free slots update from those
records. It is the main thing TapPark exists to do: replace "checking by eye" at the gate with a recorded entry and
exit, so owners can see where to park before they arrive.

**How it works**

1. **Admin** adds the parking areas and their capacity (Dashboard > Manage Parking Areas).
2. **Owner** adds their campus ID number and registers their vehicles (Dashboard > My Vehicles).
3. At the gate, the **guard** types the owner's campus ID number or plate on the gate screen (`/dashboard/guard/`).
   - If the vehicle is outside, the guard picks the area the owner chose and presses **Check in**. Full areas can't
     be chosen. This creates an `entry_log` record linked to the vehicle, the area, and the guard.
   - If the vehicle is inside, the guard presses **Check out**. This creates an `exit_log` record and closes the entry.
4. Free slots (capacity minus vehicles inside) update right away on every dashboard. They are computed from the
   records, not stored, so they can't drift out of sync.
5. A guard can **correct** (area or entry time) or **undo** an active entry they recorded. Admins can do this for any
   active entry.
6. **Owners** see Parking Availability and their own My Parking History; **admins** see all parking history with a
   search and an Inside / Exited filter.

**Data model** (`parking` app, PostgreSQL on Supabase)

| Table | Key fields | Relationships |
|---|---|---|
| `parking_area` | name (unique), capacity | `created_by` → `account` |
| `vehicle_owner` | campus ID number (unique), owner type | one-to-one → `account` |
| `vehicle` | plate number (unique), type, description | `owner` → `vehicle_owner` |
| `entry_log` | entry time, status (Inside / Exited) | `vehicle` → `vehicle`, `area` → `parking_area`, `recorded_by` → `account` |
| `exit_log` | exit time | one-to-one `entry` → `entry_log`, `recorded_by` → `account` |

Database rules: only one active entry per vehicle, capacity of at least 1, case-insensitive unique area names and
plates, and valid status, type, and owner-type values.

## Tech stack

- Python 3.12+ and Django 5.2 LTS (Django templates for the frontend)
- PostgreSQL hosted on Supabase (`psycopg`, `dj-database-url`)
- `python-dotenv` for environment settings, `Pillow` for profile photos
- Bootstrap 5 (CDN)
- Deployment: Render (free web service), gunicorn, WhiteNoise

## Setup on Windows

You need Python 3.12 or newer, Git, and a Supabase project. Run these in PowerShell.

1. Clone the repository and open the folder:

   ```powershell
   git clone https://github.com/zoreladreanjava/TapPark-Java-Zorel-G5.git
   cd TapPark-Java-Zorel-G5
   ```

2. Create and activate a virtual environment:

   ```powershell
   python -m venv venv
   venv\Scripts\activate
   ```

   If PowerShell says running scripts is disabled, run
   `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` once and try again.

3. Install the packages:

   ```powershell
   pip install -r requirements.txt
   ```

4. Create your `.env` file from the example:

   ```powershell
   copy .env.example .env
   ```

   Open `.env` and fill in:

   - `SECRET_KEY`: a long random string. To make one:
     `python -c "import secrets; print(secrets.token_urlsafe(50))"`
   - `DATABASE_URL`: in Supabase, click **Connect** and copy the **Session pooler** connection string
     (the host ends in `pooler.supabase.com`). Replace `[YOUR-PASSWORD]` with your database password.
     Do not use the Direct connection string. It only works on IPv6 networks.

   `.env` is listed in `.gitignore`, so it is never committed.

5. Create the database tables:

   ```powershell
   python manage.py migrate
   ```

6. Create the first administrator account:

   ```powershell
   python manage.py createsuperuser
   ```

7. (Optional) Create the test accounts and sample data (3 areas, 3 vehicles, 1 parked car):

   ```powershell
   python manage.py seed_demo
   ```

   This creates `test_admin`, `test_guard`, `test_owner` and `test_owner2`, all with the test-only password
   `TapPark-Test-2026`. Running it again doesn't create duplicates.

8. Start the server and open http://127.0.0.1:8000/:

   ```powershell
   python manage.py runserver
   ```

   If port 8000 is already in use (for example by XAMPP), run `python manage.py runserver 8080` and open
   http://127.0.0.1:8080/ instead.

9. Supabase security: after `migrate` creates new tables, enable Row Level Security on them in the Supabase SQL
   Editor. Django isn't affected, because it connects as the table owner:

   ```sql
   do $$
   declare r record;
   begin
     for r in select tablename from pg_tables where schemaname = 'public' loop
       execute format('alter table public.%I enable row level security', r.tablename);
     end loop;
   end $$;
   ```

## Roles

| Role | How the account is created | What they can do |
|---|---|---|
| Admin | `python manage.py createsuperuser` (the role is set to Admin automatically) | Overview with live free slots and account counts; manage parking areas; view all owners and vehicles; view all parking history and correct or undo any active entry; Manage Staff |
| Guard | Created by an admin under Dashboard > Manage Staff > New guard account | Gate screen: find a vehicle by campus ID number or plate, check in, check out, see who is parked, correct or undo their own active entries |
| Owner | Public registration form at `/register/` | Parking Availability; My Vehicles (add, edit, remove their own); My Parking History (their own records only) |

Registration always creates an Owner. Nobody can choose their own role.

## Account Feature checklist

- [x] Custom `Account` user model (`account` table) with roles Admin, Guard, and Owner, enforced by a database check
- [x] Email stored in lowercase and unique regardless of letter case
- [x] Registration with field-level validation (required fields, email format, duplicate username, duplicate email,
      password match, Django's password rules); passwords are hashed
- [x] Login with clear error messages, including for deactivated accounts
- [x] Logout (POST) that ends the session
- [x] Role-based dashboards; opening another role's dashboard shows a 403 "Access denied" page
- [x] Logged-out users are sent to the login page and returned afterwards (`?next=`)
- [x] Profile page with photo or initials, editable name, email, contact number, and photo (max 2 MB)
- [x] Password change that keeps the user logged in
- [x] Admin staff management: list with search and role filter, create guard accounts, activate or deactivate staff
      (an admin cannot deactivate themselves)
- [x] Automated tests in `accounts/tests.py`

## Core Feature checklist (Vehicle Entry & Exit)

- [x] Models and migrations for `parking_area`, `vehicle_owner`, `vehicle`, `entry_log`, `exit_log` on Supabase
- [x] Create: guards check vehicles in and out; admins add areas; owners register vehicles
- [x] Read: gate screen, Parking Availability, My Parking History, admin Parking History with search and filter
- [x] Update: correct an active entry's area or time; edit areas and vehicles
- [x] Delete: undo an entry recorded by mistake; remove areas and vehicles that have no parking records
- [x] Validation with clear messages: required fields, plate and ID number formats, duplicates, full areas,
      vehicle already inside, entry time in the future, capacity below vehicles parked
- [x] Records linked to the user who created them (`recorded_by`, `created_by`, owner's own vehicles)
- [x] Role-based access: each page checks the role; owners only see and change their own vehicles and history,
      guards only correct or undo their own entries
- [x] Automated tests in `parking/tests.py`
- [x] Implementation report: `docs/TapPark-Java-Zorel-G5-PD2.pdf`

## Deployment (Project Development 4)

The live site runs on **Render** (free web service, Singapore region) and uses the same **Supabase PostgreSQL**
database (Session pooler). It deploys automatically from the `main` branch.

**Production setup in the code**

- `config/settings.py` reads every secret and switch from environment variables: `SECRET_KEY`, `DATABASE_URL`,
  `DEBUG` (False when deployed), `ALLOWED_HOSTS` and `CSRF_TRUSTED_ORIGINS` (Render's own domain is added
  automatically from `RENDER_EXTERNAL_HOSTNAME`), `COOKIES_SECURE`, `SECURE_SSL_REDIRECT`, `SERVE_MEDIA`.
- **WhiteNoise** serves the static files (CSS) collected by `collectstatic`, compressed and cached.
- **gunicorn** is the production server (not `runserver`).
- `build.sh` installs the packages, runs `collectstatic`, and applies migrations on every deploy.
- `.python-version` pins Python 3.13 on Render.

**Steps I followed**

1. Merged the production settings into `main` (branch `deploy/production-settings`).
2. On https://render.com: signed in with GitHub, then **New → Web Service** and picked this repository.
3. Settings: Name `tappark`, Language Python 3, Branch `main`, Region Singapore (same region as the Supabase
   database), Instance type Free.
   - Build Command: `bash build.sh`
   - Start Command: `gunicorn config.wsgi:application --bind 0.0.0.0:$PORT --workers 2 --timeout 120`
4. Environment variables on Render (never in the code):

   | Key | Value |
   |---|---|
   | `SECRET_KEY` | generated by Render |
   | `DATABASE_URL` | Supabase Session pooler connection string |
   | `DEBUG` | `False` |
   | `COOKIES_SECURE` | `True` |
   | `SECURE_SSL_REDIRECT` | `True` |
   | `SERVE_MEDIA` | `True` |

5. Clicked **Deploy web service**. The build log showed `collectstatic`, "No migrations to apply" (the Supabase
   database was already migrated), and "Your service is live".
6. Checked the live site in a private window: HTTPS, CSS, login for each test account, the gate screen, the custom
   404 page for an unknown URL, and a 403 for a guard opening an admin page.
7. The test accounts and sample data come from `python manage.py seed_demo` (already run on the shared database).

**Known limits of the free hosting:** the instance sleeps when idle (slow first load), and uploaded profile photos
are stored on the instance's disk, so they can disappear after a redeploy or restart (the account itself is kept).
## Hardening (Project Development 3)

- [x] PD2 issues fixed: every Correct / Undo is logged in `record_correction` with a required reason (ISS-01);
      availability pages refresh every 30 seconds (ISS-02); old profile photo files are deleted (ISS-03)
- [x] Server-side validation on every form, with clear success and error messages
- [x] Business rules: no check-in to a full area (the area row is locked during check-in, so two guards can't take
      the last slot), one active entry per vehicle, no double check-out, no future entry times, no removing records
      that history depends on
- [x] Custom 400, 403, 404 and 500 pages (`templates/`); unknown IDs give 404 instead of crashing
- [x] Every view requires login and checks the role in the view; owners and guards can't open other users' records
- [x] CSRF token on every POST form; deletes and updates are POST only and ask for confirmation
- [x] Django ORM only (no raw SQL), no `|safe` on user input, secrets and `DEBUG` in `.env`
- [x] Multi-step saves in `transaction.atomic()`, redirect after every successful POST, `select_related` /
      `prefetch_related` on list pages
- [x] Report: `docs/TapPark-Java-Zorel-G5-PD3.pdf`

## Running the tests

With the virtual environment active, run:

```powershell
python manage.py test
```

This runs all tests (`accounts/tests.py` and `parking/tests.py`, 75 tests) and should end with `OK`.
To run only one app, add its name, for example `python manage.py test parking`.

- Django creates a separate `test_postgres` database on your Supabase project, so your real data is not touched.
  Each test runs in a transaction that is rolled back afterwards.
- The project uses a small custom test runner (`config/test_runner.py`) that always keeps the test database
  (the same as `--keepdb`). Supabase's connection pooler can keep a connection to `test_postgres` open, which would
  otherwise stop Django from deleting it at the end. Because of this runner, plain `python manage.py test` works
  without a "delete the test database?" prompt.
- The first run takes longer, because it creates the test database and its tables. A full run takes about 3 minutes
  over the internet.