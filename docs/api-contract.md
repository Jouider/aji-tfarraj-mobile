# Aji Tfarraj API Documentation

API contract for mobile (Flutter) and frontend (SPA) developers.

---

## General Information

| Property | Value |
|----------|-------|
| Base URL (Production) | `https://aji-tfarraj-backend-production.up.railway.app` |
| Base URL (Local) | `http://localhost:8000` |
| Content-Type | `application/json` |
| Authentication | Bearer Token (Sanctum) |

### Postman Collection

For quick API testing, import the Postman collection and environment files:

| File | Description |
|------|-------------|
| [aji-tfarraj.postman_collection.json](postman/aji-tfarraj.postman_collection.json) | Complete API collection with all endpoints and test scripts |
| [aji-tfarraj.postman_environment.json](postman/aji-tfarraj.postman_environment.json) | Production environment variables |
| [aji-tfarraj-local.postman_environment.json](postman/aji-tfarraj-local.postman_environment.json) | Local development environment variables |

**Quick Start:**
1. Import the collection file into Postman
2. Import the environment file (production or local)
3. Select the environment from the dropdown
4. Run "Login (Client)" to authenticate
5. Start testing endpoints!

### Admin Panel

| Property | Value |
|----------|-------|
| URL | `https://aji-tfarraj-backend-production.up.railway.app/admin` |
| Email | `admin@ajitfarraj.ma` |
| Password | `Admin@2026!` |

> **Note:** Only users with `admin` role can access the Filament admin panel.

### Required Headers

```http
Accept: application/json
Content-Type: application/json
```

For protected endpoints, add:

```http
Authorization: Bearer <token>
```

---

## User Roles

The API supports three user roles:

| Role | Value | Description |
|------|-------|-------------|
| Client | `client` | Default role for mobile app users. Can create reservations, view shows, etc. |
| Staff | `staff` | Staff members who can perform check-ins at events. |
| Admin | `admin` | Administrators with full access to Filament panel and all API endpoints. |

### Role-based Access

| Endpoint Type | Allowed Roles |
|---------------|---------------|
| Public endpoints | Everyone (no auth required) |
| Protected endpoints | All authenticated users |
| Staff endpoints | `staff`, `admin` |
| Admin panel | `admin` only |

---

## Authentication

### Register

Create a new user account.

```
POST /api/auth/register
```

**Request Body**

| Field | Type | Required | Rules |
|-------|------|----------|-------|
| name | string | ✅ | max 100 characters |
| email | string | ✅ | valid email, unique |
| password | string | ✅ | min 8 characters |
| password_confirmation | string | ✅ | must match password |

**Request Example**

```json
{
  "name": "Ahmed Benjelloun",
  "email": "ahmed@example.com",
  "password": "securepass123",
  "password_confirmation": "securepass123"
}
```

**Success Response** `201 Created`

```json
{
  "token": "1|a9b8c7d6e5f4g3h2i1j0k9l8m7n6o5p4q3r2s1t0",
  "user": {
    "id": 1,
    "name": "Ahmed Benjelloun",
    "email": "ahmed@example.com",
    "created_at": "2026-01-30T10:00:00.000000Z",
    "updated_at": "2026-01-30T10:00:00.000000Z"
  }
}
```

**Error Response** `422 Unprocessable Entity`

```json
{
  "message": "The email has already been taken.",
  "errors": {
    "email": ["The email has already been taken."]
  }
}
```

---

### Login

Authenticate and receive a token.

```
POST /api/auth/login
```

**Request Body**

| Field | Type | Required |
|-------|------|----------|
| email | string | ✅ |
| password | string | ✅ |

**Request Example**

```json
{
  "email": "ahmed@example.com",
  "password": "securepass123"
}
```

**Success Response** `200 OK`

```json
{
  "token": "2|x1y2z3a4b5c6d7e8f9g0h1i2j3k4l5m6n7o8p9q0",
  "user": {
    "id": 1,
    "name": "Ahmed Benjelloun",
    "email": "ahmed@example.com",
    "created_at": "2026-01-30T10:00:00.000000Z",
    "updated_at": "2026-01-30T10:00:00.000000Z"
  }
}
```

**Error Response** `401 Unauthorized`

```json
{
  "message": "Invalid credentials"
}
```

---

### Get Current User

Retrieve the authenticated user's profile.

```
GET /api/auth/me
```

🔒 **Requires Authentication**

**Success Response** `200 OK`

```json
{
  "id": 1,
  "name": "Ahmed Benjelloun",
  "email": "ahmed@example.com",
  "email_verified_at": null,
  "created_at": "2026-01-30T10:00:00.000000Z",
  "updated_at": "2026-01-30T10:00:00.000000Z",
  "reliability": {
    "priority_reduced": false,
    "absences": 1,
    "absences_limit": 2,
    "presence_bonus": 10
  }
}
```

`reliability` — the attendance rule as it applies to them: `presence_bonus`
points are added (ledger type `presence_bonus`, its own line next to
`attendance`) every time they are scanned at the door. After
`absences_limit` absences (approved, never came, recording not cancelled)
their pending requests come after the others' (`priority_reduced`). Only
absences of the last 90 days and since their last presence count: coming
again gives the priority back at once. Cancelling in the app (« Je ne viens
plus ») is never an absence.


**Error Response** `401 Unauthorized`

```json
{
  "message": "Unauthenticated."
}
```

---

### Logout

Revoke the current access token.

```
POST /api/auth/logout
```

🔒 **Requires Authentication**

**Success Response** `200 OK`

```json
{
  "message": "Logged out"
}
```

---

## Shows

### List Shows

Get paginated list of upcoming active shows with optional filters and search.

```
GET /api/shows
```

🌐 **Public**

**Query Parameters**

| Parameter | Type | Required | Default | Description |
|-----------|------|----------|---------|-------------|
| page | integer | ❌ | 1 | Page number |
| per_page | integer | ❌ | 10 | Items per page (max: 50) |
| city | string | ❌ | - | Filter by city (case-insensitive exact match) |
| channel | string | ❌ | - | Filter by channel (case-insensitive exact match) |
| q | string | ❌ | - | Search in title and description (partial match) |

**Request Examples**

```
GET /api/shows
GET /api/shows?page=2&per_page=5
GET /api/shows?city=Casablanca
GET /api/shows?channel=2M
GET /api/shows?q=Lalla
GET /api/shows?city=Casablanca&channel=2M&q=show&per_page=10
```

**Default Constraints**

- Only shows where `is_active = true`
- Only future shows (`starts_at >= now()`)
- Ordered by `starts_at` ascending

**Success Response** `200 OK`

```json
{
  "current_page": 1,
  "data": [
    {
      "id": 1,
      "title": "Lalla Laaroussa",
      "description": "برنامج ترفيهي يجمع بين الألعاب والمفاجآت",
      "channel": "2M",
      "city": "Casablanca",
      "studio": "Studio 2M Ain Sebaa",
      "starts_at": "2026-02-15T20:00:00.000000Z",
      "capacity": 150,
      "reserved_seats": 45,
      "reward_points": 50,
      "is_active": true,
      "image_url": "https://aji-tfarraj-backend-production.up.railway.app/media/shows/lalla-laaroussa.jpg",
      "created_at": "2026-01-15T09:00:00.000000Z",
      "updated_at": "2026-01-20T14:30:00.000000Z"
    },
    {
      "id": 2,
      "title": "Rachid Show",
      "description": "برنامج حواري كوميدي مع النجم رشيد",
      "channel": "Al Aoula",
      "city": "Rabat",
      "studio": "Studio SNRT Rabat",
      "starts_at": "2026-02-20T21:30:00.000000Z",
      "capacity": 200,
      "reserved_seats": 78,
      "reward_points": null,
      "is_active": true,
      "image_url": null,
      "created_at": "2026-01-10T11:00:00.000000Z",
      "updated_at": "2026-01-25T16:45:00.000000Z"
    }
  ],
  "first_page_url": "https://api.example.com/api/shows?page=1",
  "from": 1,
  "last_page": 3,
  "last_page_url": "https://api.example.com/api/shows?page=3",
  "links": [
    { "url": null, "label": "&laquo; Previous", "active": false },
    { "url": "https://api.example.com/api/shows?page=1", "label": "1", "active": true },
    { "url": "https://api.example.com/api/shows?page=2", "label": "2", "active": false },
    { "url": "https://api.example.com/api/shows?page=3", "label": "3", "active": false },
    { "url": "https://api.example.com/api/shows?page=2", "label": "Next &raquo;", "active": false }
  ],
  "next_page_url": "https://api.example.com/api/shows?page=2",
  "path": "https://api.example.com/api/shows",
  "per_page": 10,
  "prev_page_url": null,
  "to": 10,
  "total": 25
}
```

**Empty Response** `200 OK`

```json
{
  "current_page": 1,
  "data": [],
  "first_page_url": "https://api.example.com/api/shows?page=1",
  "from": null,
  "last_page": 1,
  "last_page_url": "https://api.example.com/api/shows?page=1",
  "links": [
    { "url": null, "label": "&laquo; Previous", "active": false },
    { "url": "https://api.example.com/api/shows?page=1", "label": "1", "active": true },
    { "url": null, "label": "Next &raquo;", "active": false }
  ],
  "next_page_url": null,
  "path": "https://api.example.com/api/shows",
  "per_page": 10,
  "prev_page_url": null,
  "to": null,
  "total": 0
}
```

**Validation Error Response** `422 Unprocessable Entity`

```json
{
  "message": "The per page field must not be greater than 50.",
  "errors": {
    "per_page": ["The per page field must not be greater than 50."]
  }
}
```

---

### Get Show Details

Get details of a specific show.

```
GET /api/shows/{id}
```

🌐 **Public**

**Path Parameters**

| Parameter | Type | Description |
|-----------|------|-------------|
| id | integer | Show ID |

**Success Response** `200 OK`

```json
{
  "id": 1,
  "title": "Lalla Laaroussa",
  "description": "برنامج ترفيهي يجمع بين الألعاب والمفاجآت",
  "channel": "2M",
  "city": "Casablanca",
  "studio": "Studio 2M Ain Sebaa",
  "starts_at": "2026-02-15T20:00:00.000000Z",
  "capacity": 150,
  "reserved_seats": 45,
  "reward_points": 50,
  "is_active": true,
  "image_url": "https://aji-tfarraj-backend-production.up.railway.app/storage/shows/lalla-laaroussa.jpg",
  "created_at": "2026-01-15T09:00:00.000000Z",
  "updated_at": "2026-01-20T14:30:00.000000Z"
}
```

> **Note:** `reward_points` may be `null`. If null, the default reward (20 points) is used when the user checks in.
```

**Error Response** `404 Not Found`

```json
{
  "message": "No query results for model [Show]."
}
```

---

## Reservations

### Create Reservation

Submit a reservation request for a show.

```
POST /api/reservations
```

🔒 **Requires Authentication**

**Request Body**

| Field | Type | Required | Rules |
|-------|------|----------|-------|
| show_id | integer | ✅ | must exist in shows |
| seats | integer | ✅ | min: 1, max: 4 |

**Request Example**

```json
{
  "show_id": 1,
  "seats": 2
}
```

**Success Response** `201 Created`

```json
{
  "id": 15,
  "user_id": 1,
  "show_id": 1,
  "seats": 2,
  "status": "pending_review",
  "expires_at": null,
  "rejection_reason": null,
  "created_at": "2026-01-30T12:00:00.000000Z",
  "updated_at": "2026-01-30T12:00:00.000000Z"
}
```

**Validation Error Response** `422 Unprocessable Entity`

```json
{
  "message": "The show id field is required.",
  "errors": {
    "show_id": ["The show id field is required."],
    "seats": ["The seats field must be at least 1."]
  }
}
```

---

### List My Reservations

Get all reservations for the authenticated user.

```
GET /api/me/reservations
```

🔒 **Requires Authentication**

**Success Response** `200 OK`

```json
[
  {
    "id": 15,
    "user_id": 1,
    "show_id": 1,
    "seats": 2,
    "status": "approved",
    "expires_at": null,
    "rejection_reason": null,
    "created_at": "2026-01-30T12:00:00.000000Z",
    "updated_at": "2026-01-30T14:00:00.000000Z",
    "show": {
      "id": 1,
      "title": "Lalla Laaroussa",
      "description": "برنامج ترفيهي يجمع بين الألعاب والمفاجآت",
      "channel": "2M",
      "city": "Casablanca",
      "studio": "Studio 2M Ain Sebaa",
      "starts_at": "2026-02-15T20:00:00.000000Z",
      "capacity": 150,
      "reserved_seats": 47,
      "is_active": true,
      "created_at": "2026-01-15T09:00:00.000000Z",
      "updated_at": "2026-01-30T14:00:00.000000Z"
    }
  },
  {
    "id": 12,
    "user_id": 1,
    "show_id": 2,
    "seats": 1,
    "status": "rejected",
    "expires_at": null,
    "rejection_reason": "No more seats available for this date.",
    "created_at": "2026-01-25T10:00:00.000000Z",
    "updated_at": "2026-01-26T09:00:00.000000Z",
    "show": {
      "id": 2,
      "title": "Rachid Show",
      "description": "برنامج حواري كوميدي مع النجم رشيد",
      "channel": "Al Aoula",
      "city": "Rabat",
      "studio": "Studio SNRT Rabat",
      "starts_at": "2026-02-20T21:30:00.000000Z",
      "capacity": 200,
      "reserved_seats": 200,
      "is_active": true,
      "created_at": "2026-01-10T11:00:00.000000Z",
      "updated_at": "2026-01-26T09:00:00.000000Z"
    }
  }
]
```

> **Note:** Results are ordered by `created_at` descending (most recent first).

---

### Get Reservation Details

Get details of a specific reservation.

```
GET /api/reservations/{id}
```

🔒 **Requires Authentication**

⚠️ **Authorization:** User must own this reservation.

**Path Parameters**

| Parameter | Type | Description |
|-----------|------|-------------|
| id | integer | Reservation ID |

**Success Response** `200 OK`

```json
{
  "id": 15,
  "user_id": 1,
  "show_id": 1,
  "seats": 2,
  "status": "approved",
  "expires_at": null,
  "rejection_reason": null,
  "created_at": "2026-01-30T12:00:00.000000Z",
  "updated_at": "2026-01-30T14:00:00.000000Z",
  "show": {
    "id": 1,
    "title": "Lalla Laaroussa",
    "description": "برنامج ترفيهي يجمع بين الألعاب والمفاجآت",
    "channel": "2M",
    "city": "Casablanca",
    "studio": "Studio 2M Ain Sebaa",
    "starts_at": "2026-02-15T20:00:00.000000Z",
    "capacity": 150,
    "reserved_seats": 47,
    "is_active": true,
    "created_at": "2026-01-15T09:00:00.000000Z",
    "updated_at": "2026-01-30T14:00:00.000000Z"
  },
  "ticket": {
    "id": 8,
    "reservation_id": 15,
    "ticket_code": "AT-2026-000008",
    "qr_token": "550e8400-e29b-41d4-a716-446655440000",
    "generated_at": "2026-01-30T14:00:00.000000Z",
    "checked_in_at": null,
    "created_at": "2026-01-30T14:00:00.000000Z",
    "updated_at": "2026-01-30T14:00:00.000000Z"
  }
}
```

> **Note:** The `ticket` field is `null` if the reservation is not yet approved.

**Error Response** `403 Forbidden`

```json
{
  "message": "Forbidden"
}
```

**Error Response** `404 Not Found`

```json
{
  "message": "No query results for model [Reservation]."
}
```

---

### Cancel Reservation

Withdraw a pending request, or give back a confirmed seat the user can no
longer use. Freeing a seat early keeps the headcount right and hands the seat
to the waiting list instead of leaving an empty chair.

```
POST /api/reservations/{id}/cancel
```

🔒 **Requires Authentication**

⚠️ **Authorization:** User must own this reservation.

⚠️ **Allowed when status is:** `pending_review`, `contacting`, or `approved`.
An `approved` reservation can be cancelled only until the recording starts
(`episode.starts_at`) and only while its ticket has not been scanned at the
door.

**When an `approved` reservation is cancelled**

- Its seats go back to the episode (`reserved_seats` decreases).
- The ticket stops opening the door and leaves `GET /api/me/ticket`.
- `follow_up_status` becomes `cancelled` and a line is added to the staff
  notes; staff get a « Place confirmée libérée » notification.
- The seat is offered at once, by push (`kind: waitlist_seat_offered`), to the
  next person on that recording's waiting list (« sûr » before « pas sûr »,
  a reduced priority last, then first on the list first). That reservation
  then reads `attendance.seat_offered: true` and can answer « Je viens »
  (see below). The staff notification names who it was offered to.

This is the app's « Je ne viens plus ».

**Path Parameters**

| Parameter | Type | Description |
|-----------|------|-------------|
| id | integer | Reservation ID |

**Success Response** `200 OK`

```json
{
  "message": "Cancelled"
}
```

**Error Response** `403 Forbidden` (not owner)

```json
{
  "message": "Forbidden"
}
```

**Error Response** `422 Unprocessable Entity` (closed status, or ticket already scanned)

```json
{
  "message": "Reservation cannot be cancelled at this stage",
  "code": "RESERVATION_NOT_CANCELLABLE"
}
```

**Error Response** `422 Unprocessable Entity` (approved, recording already started)

```json
{
  "message": "The recording has already started",
  "code": "RECORDING_STARTED"
}
```

### Confirm Attendance (« Je viens »)

The day before the recording (from midnight, Casablanca time) and on the day,
an approved member says they are still coming. On the waiting list, the same
answer takes a seat that was offered to them (or, on the day, says they can
come if one frees up). « Je ne viens plus » is `POST /cancel`.

```
POST /api/reservations/{id}/confirm
```

🔒 **Requires Authentication** · ⚠️ User must own this reservation.

- **Approved:** sets `attendance.confirmed_at` (once: saying it twice changes
  nothing). The staff call list counts it as confirmed (`follow_up_status`
  `confirmed` unless the team already set something else) and a line is
  added to the staff notes.
- **Waiting list** (`waitlist: "waiting"`, a seat offered or the day itself):
  the reservation becomes `waitlist: "coming"` and the team is notified
  (« Vient (liste d'attente) »). **It is not approved by this call**: the
  final approval stays with the team.

**Success Response** `200 OK`: the reservation, as `GET /api/reservations/{id}`.

**Error Responses** `422 Unprocessable Entity`

| `code` | When |
|--------|------|
| `CONFIRMATION_NOT_OPEN` | Approved, but before the day before |
| `RECORDING_STARTED` | The recording has started |
| `RESERVATION_NOT_CONFIRMABLE` | Any other status, or the waiting list without an offer before the day |

`403 Forbidden` when the reservation is someone else's.

### The `attendance` object

Every reservation the app reads (`GET /api/me/reservations`,
`GET /api/reservations/{id}`, `POST …/confirm`) and the ticket's reservation
(`GET /api/me/ticket`) carry:

```json
"attendance": {
  "can_confirm": true,
  "confirmed_at": null,
  "confirm_opens_at": "2026-12-11T00:00:00+00:00",
  "seat_offered": false,
  "shuttle": {
    "pickup_point": "Place Mohammed V",
    "pickup_point_ar": "ساحة محمد الخامس",
    "pickup_at": "2026-12-12T17:30:00+00:00",
    "return_point": "Hay Hassani",
    "return_point_ar": "الحي الحسني"
  }
}
```

- `can_confirm`: « Je viens » can be said now.
- `confirm_opens_at`: approved reservations only.
- `seat_offered`: on the waiting list, a freed seat was offered to them.
- `shuttle`: null when there is none. `pickup_*` is the recording's outbound
  shuttle (left out when they said they come straight to the studio);
  `return_*` the stop they chose for the way back.

### Reminders (push)

Data payload `{ "type": "reservation", "reservation_id": "…", "kind": "…" }`,
opened on « Ma réservation »:

| `kind` | When |
|--------|------|
| `reminder_day_before` | The day before, 18:00–22:00, not confirmed yet: « Tu viens toujours ? » |
| `reminder_day_before_confirmed` | Same, already confirmed: « À demain » |
| `reminder_soon` | About 3 h before the recording |
| `waitlist_seat_offered` | A seat freed for them on the waiting list |
| `priority_reduced` | (no `reservation_id`) priority reduced after two absences |

The time and the shuttle (outbound pickup, return stop) are in the text.

---

## Ticket

### Get My Ticket

Get the latest approved ticket for the authenticated user.

```
GET /api/me/ticket
```

🔒 **Requires Authentication**

**Success Response** `200 OK` (ticket exists)

```json
{
  "id": 8,
  "reservation_id": 15,
  "ticket_code": "AT-2026-000008",
  "qr_token": "550e8400-e29b-41d4-a716-446655440000",
  "generated_at": "2026-01-30T14:00:00.000000Z",
  "checked_in_at": null,
  "created_at": "2026-01-30T14:00:00.000000Z",
  "updated_at": "2026-01-30T14:00:00.000000Z",
  "reservation": {
    "id": 15,
    "user_id": 1,
    "show_id": 1,
    "seats": 2,
    "status": "approved",
    "expires_at": null,
    "rejection_reason": null,
    "created_at": "2026-01-30T12:00:00.000000Z",
    "updated_at": "2026-01-30T14:00:00.000000Z",
    "show": {
      "id": 1,
      "title": "Lalla Laaroussa",
      "description": "برنامج ترفيهي يجمع بين الألعاب والمفاجآت",
      "channel": "2M",
      "city": "Casablanca",
      "studio": "Studio 2M Ain Sebaa",
      "starts_at": "2026-02-15T20:00:00.000000Z",
      "capacity": 150,
      "reserved_seats": 47,
      "is_active": true,
      "created_at": "2026-01-15T09:00:00.000000Z",
      "updated_at": "2026-01-30T14:00:00.000000Z"
    }
  }
}
```

**Success Response** `200 OK` (no approved ticket)

```json
null
```

---

## Devices

### Register Device

Register a device for push notifications. If the device token already exists, it will be updated with the new user and details.

```
POST /api/devices/register
```

🔒 **Requires Authentication**

**Request Body**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| token | string | ✅ | FCM/APNs device token |
| platform | string | ✅ | Device platform: `ios` or `android` |
| device_name | string | ❌ | Optional device name (e.g., "iPhone 15 Pro") |

**Request Example**

```json
{
  "token": "fcm-token-abc123xyz...",
  "platform": "ios",
  "device_name": "iPhone 15 Pro"
}
```

**Success Response** `200 OK`

```json
{
  "success": true
}
```

**Error Response** `401 Unauthenticated`

```json
{
  "message": "Unauthenticated."
}
```

**Error Response** `422 Unprocessable Entity` (validation)

```json
{
  "message": "The platform field must be ios or android.",
  "errors": {
    "platform": ["The platform field must be ios or android."]
  }
}
```

**Notes:**
- Call this endpoint after user login and whenever the device token changes
- The same token can only be associated with one user at a time
- If a token is re-registered by a different user, ownership transfers to the new user

---

## Staff Check-in

### Check-in Ticket

Validate and check-in a ticket using QR token or ticket code. This endpoint is used by staff members at the venue entrance.

```
POST /api/staff/check-in
```

🔒 **Requires Authentication**

🛡️ **Requires Role:** `staff` or `admin`

**Request Body**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| qr_token | string | ⚠️ | UUID from QR code scan (required if `ticket_code` not provided) |
| ticket_code | string | ⚠️ | Manual ticket code entry (required if `qr_token` not provided) |

> **Note:** Provide either `qr_token` OR `ticket_code`, not both.

**Request Example (QR Token)**

```json
{
  "qr_token": "550e8400-e29b-41d4-a716-446655440000"
}
```

**Request Example (Ticket Code)**

```json
{
  "ticket_code": "AT-2026-000008"
}
```

**Success Response** `200 OK`

```json
{
  "ticket_code": "AT-2026-000008",
  "checked_in_at": "2026-02-15T19:45:00.000000Z",
  "user": {
    "id": 1,
    "name": "Ahmed Benjelloun",
    "email": "ahmed@example.com"
  },
  "show": {
    "id": 1,
    "title": "Lalla Laaroussa",
    "city": "Casablanca",
    "starts_at": "2026-02-15T20:00:00.000000Z"
  }
}
```

**Error Response** `401 Unauthenticated`

```json
{
  "message": "Unauthenticated."
}
```

**Error Response** `403 Forbidden` (insufficient role)

```json
{
  "message": "Unauthorized. Staff access required."
}
```

**Error Response** `404 Not Found` (invalid token/code)

```json
{
  "message": "Ticket not found"
}
```

**Error Response** `409 Conflict` (already checked-in)

```json
{
  "message": "Ticket already checked in",
  "checked_in_at": "2026-02-15T19:30:00.000000Z"
}
```

**Error Response** `422 Unprocessable Entity` (validation)

```json
{
  "message": "The qr token field is required when ticket code is not present.",
  "errors": {
    "qr_token": ["The qr token field is required when ticket code is not present."]
  }
}
```

---

## Reservation Status Lifecycle

| Status | Description | User Action Available |
|--------|-------------|----------------------|
| `pending_review` | Reservation submitted, awaiting staff review | Can cancel |
| `contacting` | Staff is contacting the user for confirmation | Can cancel |
| `approved` | Reservation confirmed, ticket generated | View ticket; can cancel until the recording starts |
| `rejected` | Reservation denied by staff (see `rejection_reason`) | Submit new request |
| `cancelled` | User cancelled the reservation | Submit new request |
| `expired` | Reservation expired (not confirmed in time) | Submit new request |
| `checked_in` | User attended the show | — |

### Status Flow Diagram

```
                    ┌──────────────┐
                    │   Created    │
                    └──────┬───────┘
                           │
                           ▼
                  ┌────────────────┐
         ┌───────│ pending_review │───────┐
         │       └────────┬───────┘       │
         │                │               │
    User cancels    Staff reviews    Time expires
         │                │               │
         ▼                ▼               ▼
   ┌───────────┐   ┌────────────┐   ┌─────────┐
   │ cancelled │   │ contacting │   │ expired │
   └───────────┘   └──────┬─────┘   └─────────┘
                          │
            ┌─────────────┼─────────────┐
            │             │             │
       User cancels  Staff approves  Staff rejects
            │             │             │
            ▼             ▼             ▼
      ┌───────────┐ ┌──────────┐ ┌──────────┐
      │ cancelled │ │ approved │ │ rejected │
      └───────────┘ └────┬─────┘ └──────────┘
                         │
                    User attends
                         │
                         ▼
                  ┌────────────┐
                  │ checked_in │
                  └────────────┘
```

---

## Notes for Frontend Developers

### Date Format

All dates are in **ISO 8601** format with timezone:

```
2026-01-30T14:00:00.000000Z
```

Use a date library (e.g., `intl` in Flutter, `dayjs` in JS) to parse and format.

### Required Headers

Always include these headers in every request:

```http
Accept: application/json
Content-Type: application/json
```

### Error Handling

Handle these HTTP status codes gracefully:

| Status | Meaning | Recommended Action |
|--------|---------|-------------------|
| `401` | Unauthenticated | Redirect to login, clear stored token |
| `403` | Forbidden | Show "Access denied" message |
| `404` | Not found | Show "Not found" message |
| `422` | Validation error | Display field-specific errors |
| `500` | Server error | Show generic error, retry later |

### Ticket Screen Logic

```
if (GET /api/me/ticket returns null) {
    Show "No ticket yet" or locked state
    Display reservation status from /api/me/reservations
} else {
    Show ticket with QR code (use qr_token)
    Display ticket_code for manual verification
}
```

### Token Storage

- Store the token securely (Keychain on iOS, EncryptedSharedPreferences on Android)
- Include in all protected requests via `Authorization: Bearer <token>`
- On logout or 401 response, clear the stored token

### Pagination

Currently, list endpoints return all results. Pagination may be added in future versions.

---

## Push Notifications

### Overview

The app receives push notifications for important events. Notifications are sent via Firebase Cloud Messaging (FCM).

### Notification Types

| Type | Trigger | Description |
|------|---------|-------------|
| `reservation` | Reservation approved | Sent when a reservation status changes to `approved` |

### Payload Format

```json
{
  "notification": {
    "title": "Reservation Approved! 🎉",
    "body": "Your reservation for \"Show Title\" has been approved. Your ticket is ready!"
  },
  "data": {
    "type": "reservation",
    "reservation_id": "123"
  }
}
```

### Mobile App Handling

When receiving a push notification:

1. Parse the `data.type` field to determine the notification type
2. For `reservation` type:
   - Navigate to the ticket screen or reservation details
   - Use `data.reservation_id` to fetch updated reservation info
3. Refresh relevant data (reservations list, ticket status)

---

## Points Ledger

### Overview

Users earn points for attending shows. Points are awarded automatically when staff checks in a ticket at the venue.

### Points Earning

| Activity | Points | Trigger |
|----------|--------|---------|
| Attendance | Show's `reward_points` or 20 (default) | Ticket check-in at venue |

> **Note:** Each show can have a custom `reward_points` value. If not set, the default of 20 points is awarded.

### Important Notes

- **Immutable Ledger**: Points ledger entries cannot be updated or deleted. If a correction is needed, a compensating entry must be created.
- **Idempotent**: Points are awarded only once per reservation. Duplicate check-in attempts will not create duplicate points.
- **Automatic**: Points are awarded automatically during the check-in process—no additional API calls needed.

---

### Get My Points

Retrieve the authenticated user's points balance and transaction history.

```
GET /api/me/points
```

🔒 **Requires Authentication**

**Success Response** `200 OK`

```json
{
  "balance": 90,
  "history": [
    {
      "id": 3,
      "type": "attendance",
      "points": 50,
      "meta": {
        "show_id": 5,
        "ticket_code": "AT-2026-000012",
        "checked_in_at": "2026-02-06T20:15:00.000000Z",
        "points_awarded": 50
      },
      "created_at": "2026-02-06T20:15:00.000000Z"
    },
    {
      "id": 2,
      "type": "attendance",
      "points": 20,
      "meta": {
        "show_id": 3,
        "ticket_code": "AT-2026-000008",
        "checked_in_at": "2026-02-01T19:30:00.000000Z",
        "points_awarded": 20
      },
      "created_at": "2026-02-01T19:30:00.000000Z"
    },
    {
      "id": 1,
      "type": "attendance",
      "points": 20,
      "meta": {
        "show_id": 1,
        "ticket_code": "AT-2026-000003",
        "checked_in_at": "2026-01-25T20:00:00.000000Z",
        "points_awarded": 20
      },
      "created_at": "2026-01-25T20:00:00.000000Z"
    }
  ]
}
```

**Response Fields**

| Field | Type | Description |
|-------|------|-------------|
| balance | integer | Total points balance (sum of all points) |
| history | array | Latest 50 ledger entries, ordered by created_at desc |
| history[].id | integer | Ledger entry ID |
| history[].type | string | Entry type (e.g., `attendance`) |
| history[].points | integer | Points amount (positive = earned) |
| history[].meta | object | Additional context (show_id, ticket_code, checked_in_at, points_awarded) |
| history[].created_at | string | ISO 8601 timestamp |

**Error Response** `401 Unauthenticated`

```json
{
  "message": "Unauthenticated."
}
```

---

### Lucky Wheel (« Roue de la chance »)

Three free spins a day (admin-set), reset at midnight `Africa/Casablanca`. The **server draws every outcome** with the weights the admin sets in *Récompenses → Roue de la chance*; the app only animates the wheel to the slice it is told. The odds stay in the admin panel: the API exposes no weights or percentages. Closed (`enabled: false`) until an admin opens it — the app then shows nothing.

Outcomes: `points` (a `wheel` ledger entry, counts toward Récompenses like any points), `retry` (nothing, the spin is used), `reward` (very rare: a pending reward request at 0 points for staff to validate; limited by a daily stock across all members).

```
GET /api/me/wheel
```

🔒 **Requires Authentication**

```json
{
  "enabled": true,
  "daily_spins": 3,
  "spins_left": 2,
  "resets_at": "2026-10-14T23:00:00+00:00",
  "slices": [
    { "type": "points", "points": 5 }, { "type": "retry", "points": 0 },
    { "type": "points", "points": 10 }, { "type": "retry", "points": 0 },
    { "type": "reward", "points": 0 }
  ],
  "jackpot": { "id": 4, "title": "Casquette 2M", "title_ar": null, "image_url": "https://…", "available_today": true },
  "points_balance": 120
}
```

`slices` is the drawing order, clockwise from the pointer. `jackpot` is `null` when no active reward is set.

```
POST /api/me/wheel/spin
```

🔒 **Requires Authentication** · throttled to 20/min

```json
{
  "outcome": "points",
  "points": 10,
  "slice": 2,
  "reward": null,
  "spins_left": 1,
  "points_balance": 130
}
```

`slice` is the index in `slices` where the wheel must stop. `reward` is `{id, title, title_ar, image_url}` when `outcome` is `reward`.

**Error** `422` — `{ "message": "…", "code": "CLOSED" | "NO_SPINS_LEFT" }`

---

## Changelog

| Version | Date | Changes |
|---------|------|---------|
| 1.5.1 | 2026-02-06 | Added per-show `reward_points` field; points ledger meta now includes `points_awarded` |
| 1.5.0 | 2026-02-06 | Added Points Ledger system with `GET /api/me/points` endpoint; points awarded on check-in |
| 1.4.0 | 2026-02-05 | Added `POST /api/devices/register` endpoint for push notification device registration |
| 1.3.0 | 2026-02-03 | Added `POST /api/staff/check-in` endpoint for ticket validation |
| 1.2.0 | 2026-01-30 | Added `image_url` field to Show responses (optional show images) |
| 1.1.0 | 2026-01-30 | Added production Railway URL, admin panel credentials |
| 1.0.0 | 2026-01-30 | Initial API release |