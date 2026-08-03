# OrderPlace — Restaurant Order Placement System

A full-stack production-ready restaurant ordering platform. Customers scan a table QR code to browse the menu and place orders. Admin, Staff, and Kitchen panels manage orders in real time via Socket.IO.

## Architecture Overview

```
order/
├── backend/                 # NestJS REST API + Socket.IO
│   ├── prisma/              # PostgreSQL schema & seed
│   └── src/
│       ├── common/          # Filters, interceptors, decorators
│       ├── gateway/         # Socket.IO realtime events
│       ├── modules/         # Feature modules (auth, orders, etc.)
│       └── prisma/          # Prisma service
├── frontend/
│   └── orderplace_app/      # Flutter (BLoC + Clean Architecture)
│       └── lib/
│           ├── core/        # Theme, router, network, DI, models
│           └── features/    # Customer, Admin, Kitchen, Staff
└── docker-compose.yml       # PostgreSQL + Redis + Backend
```

### Order Flow

```
Scan QR → Menu → Cart → Place Order → Staff Accept → Kitchen Preparing
→ Ready → Served → Payment → Complete
```

Realtime updates propagate to all connected clients via Socket.IO.

### Tech Stack

| Layer    | Technology |
|----------|------------|
| Frontend | Flutter, BLoC, GoRouter, Dio, Freezed, Socket.IO, Material 3 |
| Backend  | NestJS, Prisma, PostgreSQL, JWT, Socket.IO, Swagger |
| Infra    | Docker, Redis (optional) |

---

## Quick Start

### Prerequisites

- Node.js 20+
- Flutter 3.29+ (stable)
- Docker & Docker Compose
- PostgreSQL (or use Docker)

### 1. Start Infrastructure

```bash
docker-compose up -d postgres redis
```

### 2. Backend Setup

```bash
cd backend
cp .env.example .env
npm install
npx prisma migrate dev --name init
npm run db:seed
npm run start:dev
```

API: `http://localhost:3000/api/v1`  
Swagger: `http://localhost:3000/api/docs`

### 3. Flutter App

```bash
cd frontend/orderplace_app
flutter pub get
flutter run
```

For Android emulator, use:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1 --dart-define=SOCKET_URL=http://10.0.2.2:3000/orders
```

---

## Demo Accounts (after seed)

| Role    | Email                   | Password    |
|---------|-------------------------|-------------|
| Admin   | admin@orderplace.com    | password123 |
| Staff   | staff@orderplace.com    | password123 |
| Kitchen | kitchen@orderplace.com  | password123 |

### Project login accounts

| Role    | Email                      | Password    |
|---------|----------------------------|-------------|
| Waiter  | maharjanpragyan0@gmail.com | 123456789   |
| Kitchen | maharjanpragyan1@gmail.com | password123 |

**Demo QR codes:** `QR-T01`, `QR-T02`, … `QR-T06`

---

## API Modules

| Module       | Endpoints |
|--------------|-----------|
| Auth         | `POST /auth/login`, `/register`, `/guest`, `/refresh` |
| Restaurants  | `GET /restaurants`, `GET /restaurants/:id` |
| Tables       | `GET /tables`, `GET /tables/qr/:qrCode` |
| Categories   | `GET /categories/restaurant/:id` |
| Menu Items   | `GET /menu-items/restaurant/:id` |
| Orders       | `POST /orders`, `GET /orders/live`, `PATCH /orders/:id/status` |
| Payments     | `POST /payments` |
| Dashboard    | `GET /dashboard/stats` |
| Users        | `GET /users/profile`, `GET /users/staff` |

---

## Database Schema

**Entities:** Users, Roles, Permissions, Restaurants, Branches, Tables, Categories, MenuItems, MenuVariants, Orders, OrderItems, Payments, StaffAssignments, Notifications

**Roles:** `ADMIN`, `STAFF`, `KITCHEN`, `CUSTOMER`

**Order Status:** `PLACED` → `ACCEPTED` → `PREPARING` → `READY` → `SERVED` → `PAID` → `COMPLETED`

**Table Status:** `AVAILABLE`, `OCCUPIED`, `RESERVED`, `CLEANING`

---

## Flutter App Structure

### Customer Flow
Splash → Onboarding → Login/Guest → Restaurant Selection → QR Scan → Menu → Cart → Checkout → Order Success → Tracking

### Admin Panel
Dashboard (stats cards) · Orders · Tables (grid) · Menu Management · Staff · Settings

### Kitchen Panel
Live · Preparing · Ready · Completed tabs with status actions

### Staff Panel
Assigned orders · Accept · Serve · Payment processing

### Design System

| Token      | Value     |
|------------|-----------|
| Primary    | `#0F172A` |
| Secondary  | `#F97316` |
| Accent     | `#10B981` |
| Background | `#F8FAFC` |
| Cards      | `#FFFFFF` |

---

## Realtime (Socket.IO)

**Namespace:** `/orders`

**Client events:**
- `joinRestaurant` — `{ restaurantId }`
- `joinTable` — `{ tableId }`

**Server events:**
- `orderUpdated` — full order payload
- `tableUpdated` — table status change

---

## Docker (Full Stack)

```bash
docker-compose up --build
```

---

## Environment Variables

### Backend (`backend/.env`)

```env
DATABASE_URL=postgresql://orderplace:orderplace_secret@localhost:5432/orderplace
JWT_SECRET=your-secret-key
REDIS_URL=redis://localhost:6379
PORT=3000
```

### Flutter (dart-define)

```env
API_BASE_URL=http://localhost:3000/api/v1
SOCKET_URL=http://localhost:3000/orders
```

---

## Development Commands

```bash
# Backend
npm run start:dev          # Dev server
npm run prisma:migrate     # Run migrations
npm run db:seed            # Seed demo data
npm run build              # Production build

# Flutter
flutter run                # Run app
flutter analyze            # Static analysis
dart run build_runner build --delete-conflicting-outputs  # Codegen
```

---

## License

MIT
