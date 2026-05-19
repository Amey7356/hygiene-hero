# CivicFlow Functions API

Base URL after deployment:

`https://asia-south1-<your-project-id>.cloudfunctions.net/api`

All protected routes require:

`Authorization: Bearer <Firebase ID Token>`

## GET /health

Returns backend health.

## GET /analytics/overview

Role: `admin`

Returns:

```json
{
  "total": 24,
  "reported": 5,
  "assigned": 7,
  "inProgress": 4,
  "completed": 8,
  "completionRate": 33
}
```

## GET /drivers

Role: `admin`

Returns all driver profiles.

## GET /reports

Role-aware:

- citizen: own reports
- driver: assigned reports
- admin: all reports

## POST /reports

Role: `citizen`, `admin`

Body:

```json
{
  "category": "Mixed Waste",
  "description": "Overflowing garbage beside the market gate",
  "address": "Market Road, Kolhapur",
  "latitude": 16.705,
  "longitude": 74.2433,
  "photoUrl": "https://..."
}
```

## POST /reports/:id/assign

Role: `admin`

Body:

```json
{
  "driverId": "firebase-user-id"
}
```

## POST /reports/:id/start

Role: `driver`

Marks assigned task as `in_progress`.

## POST /reports/:id/complete

Role: `driver`, `admin`

Marks report as `completed` and sends citizen notification.

## GET /notifications

Returns current user's notifications.
