# Design Document

## Feature: App Navigation Dashboard Shell

---

## Overview

This document describes the technical design for the core navigation shell and dashboard screen of the **Finance & Agenda App** — a Flutter application for personal finance tracking and shared agenda management.

The feature establishes:
- A Material 3 theme with Teal/Emerald branding and Google Fonts Poppins typography
- A GoRouter-based navigation shell using `StatefulShellRoute.indexedStack` with 4 persistent tabs
- A fully implemented Dashboard screen (HeroCard, QuickActions, RecentTransactions)
- Placeholder screens for Transactions, Savings, and Agendas tabs

The design prioritizes clean separation of concerns, Riverpod-driven state management, and a consistent visual language across all screens.

---

## Architecture

The app follows a **feature-first layered architecture** with Riverpod as the state management backbone and GoRouter for declarative navigation.

```
lib/
├── main.dart                          # App entry point, ProviderScope, MaterialApp.router
├── router/
│   └── router.dart                    # GoRouter provider, StatefulShellRoute, shell scaffold
├── screens/
│   ├── dashboard/
│   │   └── dashboard_screen.dart      # Full dashboard UI
│   ├── transactions/
│   │   └── transactions_screen.dart   # Placeholder
│   ├── savings/
│   │   └── savings_screen.dart        # Placeholder
│   └── agendas/
│       └── agendas_screen.dart        # Placeholder
```

### Data Flow

```mermaid
graph TD
    A[main.dart / ProviderScope] --> B[MaterialApp.router]
    B --> C[routerProvider / GoRouter]
    C --> D[StatefulShellRoute]
    D --> E[AppShell Scaffold + NavigationBar]
    E --> F[DashboardScreen]
    E --> G[TransactionsScreen]
    E --> H[SavingsScreen]
    E --> I[AgendasScreen]
```

### Key Design Decisions

1. **GoRouter via Riverpod Provider** — The `GoRouter` instance is wrapped in a `Provider<GoRouter>` so it can be injected, tested, and potentially extended with auth-aware redirects in future iterations.
2. **StatefulShellRoute.indexedStack** — Preserves each tab's navigation stack independently, so switching tabs does not reset scroll position or sub-routes.
3. **Shell as a separate builder** — The `NavigationBar` lives in the shell's `builder` callback, keeping it decoupled from individual screen widgets.
4. **Dummy transaction model** — A lightweight `Transaction` data class is defined locally in `dashboard_screen.dart` for now; it will be extracted to a shared models layer in a future feature.

---

## Components and Interfaces

### 1. `AppTheme` (inline in `main.dart`)

Provides the `ThemeData` used by `MaterialApp.router`.

| Property | Value |
|---|---|
| `useMaterial3` | `true` |
| `ColorScheme.fromSeed` seed | `Color(0xFF00897B)` |
| `textTheme` | `GoogleFonts.poppinsTextTheme()` |
| Global `kBorderRadius` constant | `20.0` |

### 2. `routerProvider` (`lib/router/router.dart`)

```dart
final routerProvider = Provider<GoRouter>((ref) { ... });
```

- Defines `initialLocation: '/dashboard'`
- Contains a `StatefulShellRoute.indexedStack` with 4 `StatefulShellBranch` entries
- Implements a `redirect` callback that sends unknown paths to `/dashboard`
- The shell `builder` renders `AppShell` (the scaffold with `NavigationBar`)

### 3. `AppShell` (inline in `router.dart`)

A `StatelessWidget` that wraps `StatefulNavigationShell` and renders:
- `Scaffold` with `body: navigationShell`
- `bottomNavigationBar: NavigationBar` with 4 `NavigationDestination` items

### 4. `DashboardScreen` (`lib/screens/dashboard/dashboard_screen.dart`)

A `ConsumerWidget` composed of:

| Sub-widget | Description |
|---|---|
| `AppBar` | Greeting + CircleAvatar trailing action |
| `HeroCard` | Gradient balance card |
| `_QuickActionsRow` | 3 icon-button shortcuts |
| `_RecentTransactionsSection` | shrinkWrap ListView + "See All" + empty state |

### 5. Placeholder Screens

Each of `TransactionsScreen`, `SavingsScreen`, `AgendasScreen` is a `ConsumerWidget` rendering a `Scaffold` with a titled `AppBar` and centered body text.

---

## Data Models

### `Transaction` (local to `dashboard_screen.dart`)

```dart
class Transaction {
  final String title;
  final double amount;   // positive = income, negative = expense
  final IconData icon;   // category icon
  final String date;     // display string, e.g. "Jan 15, 2025"

  const Transaction({
    required this.title,
    required this.amount,
    required this.icon,
    required this.date,
  });
}
```

### Navigation Branch Mapping

| Index | Label | Icon | Path |
|---|---|---|---|
| 0 | Dashboard | `Icons.home` | `/dashboard` |
| 1 | Transactions | `Icons.receipt_long` | `/transactions` |
| 2 | Savings | `Icons.savings` | `/savings` |
| 3 | Agendas | `Icons.calendar_month` | `/agendas` |

---

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system — essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: Tab navigation routes to correct path

*For any* valid tab index (0–3), tapping that `NavigationDestination` should cause the router to navigate to the corresponding branch route path (`/dashboard`, `/transactions`, `/savings`, `/agendas` respectively).

**Validates: Requirements 2.4**

---

### Property 2: Unknown routes redirect to /dashboard

*For any* string that does not match a defined route path, the router's redirect function should return `/dashboard`, ensuring the user is never left on a broken route.

**Validates: Requirements 2.6**

---

### Property 3: Greeting format is correct for any username

*For any* non-empty username string, the DashboardScreen AppBar should display the text `"Hello, {username}!"` — the greeting format must hold regardless of the username value.

**Validates: Requirements 4.1**

---

### Property 4: Balance value is always displayed formatted

*For any* numeric balance value passed to the HeroCard, the card should render a non-empty formatted currency string that contains the numeric value.

**Validates: Requirements 5.2**

---

### Property 5: Transaction amount color invariant

*For any* `Transaction` item rendered in the RecentTransactions list, if `amount > 0` the displayed amount text color must be green, and if `amount < 0` the displayed amount text color must be red.

**Validates: Requirements 7.3**

---

### Property 6: QuickAction items always have icon and label

*For any* item in the QuickActions row, the rendered widget must contain both a non-null `Icon` widget and a non-empty label `Text` widget.

**Validates: Requirements 6.2**

---

## Error Handling

| Scenario | Handling |
|---|---|
| Unknown route path | `redirect` in GoRouter returns `/dashboard` |
| Empty transaction list | Dashboard renders "No recent transactions." empty-state message |
| Missing username / no auth context | Greeting falls back to `"Hello, User!"` |
| Profile avatar tap (no route yet) | `ScaffoldMessenger.showSnackBar` with placeholder message, or no-op |

---

## Testing Strategy

### Unit / Widget Tests (example-based)

Focus on concrete, specific behaviors:

- `ThemeData` has `useMaterial3: true` and correct seed color (smoke)
- `routerProvider` returns a `GoRouter` instance (smoke)
- `NavigationBar` has exactly 4 `NavigationDestination` items with correct labels (example)
- `DashboardScreen` renders `HeroCard`, `QuickActions`, `RecentTransactions` (example)
- `HeroCard` has correct gradient colors, borderRadius, minHeight (example)
- `CircleAvatar` is present in AppBar actions (example)
- "See All" button is present in RecentTransactions (example)
- Empty transaction list shows "No recent transactions." (edge case)
- Each placeholder screen renders correct AppBar title (example)

### Property-Based Tests

Using **`package:fast_check`** (Dart PBT library) with minimum **100 iterations** per property.

Each test is tagged with:
`// Feature: app-navigation-dashboard-shell, Property {N}: {property_text}`

| Property | Test Description |
|---|---|
| P1: Tab navigation | Generate random index in [0,3], verify navigation path |
| P2: Unknown route redirect | Generate arbitrary non-route strings, verify redirect returns `/dashboard` |
| P3: Greeting format | Generate arbitrary username strings, verify AppBar text format |
| P4: Balance formatting | Generate arbitrary doubles, verify HeroCard renders non-empty formatted string |
| P5: Transaction color | Generate transactions with random positive/negative amounts, verify text color |
| P6: QuickAction structure | For each of the 3 items, verify icon + label presence |

### Integration Tests

- Full app smoke test: app launches, NavigationBar visible, tab switching works
- Router redirect: navigating to `/unknown` lands on `/dashboard`
