# Mailroom (Rails)

A Ruby on Rails rewrite of the Java Swing mailroom app (github.com/rockking1379/Mailroom). Staff log incoming
packages, send them out on delivery routes, and record pick-ups. It's now a web app, so
several desks can use it at once from a browser.

## Setup

Needs Ruby (see `.ruby-version`) and Bundler.

```bash
bundle install
bin/rails db:prepare   # creates the database, loads the stops and carriers from setup.sql, and creates an admin account
bin/rails server
```

Then open http://localhost:3000. In development the first admin is `admin` / `changeme123`.
Set `ADMIN_USERNAME` / `ADMIN_PASSWORD` before `db:prepare` to choose your own (in production a
random password is printed).

Students are recognised by email domain, `grizzlies.adams.edu` by default; set
`MAILROOM_STUDENT_EMAIL_DOMAIN` to change it.

## What maps to what

| Java screen | Rails page |
|---|---|
| Login | `/session/new`, with passwords stored using bcrypt |
| OpenScreen / SubRoom (package table, "Delivered" / "Picked up" checkboxes) | **Mail desk** (`/packages`): filter by stop and status, tick boxes, save |
| ScanPackage (with Auto Fill, multiple-result picker) | **Scan package** (`/packages/new`) |
| AdvSearch | "Advanced search" on the mail desk (the filters now combine) |
| RoutePrint | **Print route** (`/route_sheet/new`): printable sheets with a signature column |
| RouteMaker / RouteManager | Admin → **Routes** |
| CreateStop / DelStop | Admin → **Stops** (stops are hidden rather than deleted) |
| CreateCarrier | Admin → **Carriers** |
| AddAccount / DelAccount | Admin → **Accounts** (accounts are deactivated, as before) |
| ETL (People.txt) | Admin → **Import people**, or `bin/rails 'mailroom:import_people[People.txt]'` |

The scan screen is built for keyboard-wedge barcode scanners. The Enter key the scanner sends
after the tracking number moves the cursor to the name instead of submitting the form.

## Moving data over from the Java app

```bash
bin/rails 'mailroom:import_legacy[path/to/mailroom.db]'
```

This copies routes, stops, carriers, accounts, people and packages. Old passwords can't be
carried over, so imported accounts get random passwords and an admin must set new ones under
Admin → Accounts.

## Tests

```bash
bin/rails test
```
