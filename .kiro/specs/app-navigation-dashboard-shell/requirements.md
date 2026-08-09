# Requirements Document

## Introduction

This feature implements the core navigation shell and dashboard screen for the Multi-User Personal Finance & Shared Agenda App. It establishes a persistent Bottom Navigation Bar with 4 main tabs (Dashboard, Transactions, Savings, Agendas) using GoRouter's `StatefulShellRoute`, and builds the full UI for the Dashboard screen including a balance hero card, quick actions, and a recent transactions list. Placeholder screens are provided for the remaining tabs so routing is fully functional from day one.

## Glossary

- **App**: The Flutter application (`finance_agenda_app`).
- **Router**: The GoRouter instance responsible for declarative navigation.
- **Shell**: The `StatefulShellRoute` scaffold that wraps all main tab screens and hosts the Bottom Navigation Bar.
- **BottomNavBar**: The `NavigationBar` (Material 3) widget rendered by the Shell with 4 destinations.
- **DashboardScreen**: The home tab screen showing balance, quick actions, and recent transactions.
- **TransactionsScreen**: Placeholder screen for the personal transactions tab.
- **SavingsScreen**: Placeholder screen for the shared & personal savings tab.
- **AgendasScreen**: Placeholder screen for the shared & personal agendas tab.
- **HeroCard**: The gradient card at the top of DashboardScreen displaying the user's total balance.
- **QuickActions**: A horizontal row of icon-buttons on DashboardScreen for common entry-point actions.
- **RecentTransactions**: A scrollable list on DashboardScreen showing the latest transaction entries.
- **Transaction**: A data record with at minimum a title, amount, category, and date.
- **AppTheme**: The Material 3 `ThemeData` configured with a Teal/Emerald primary seed color and Google Fonts typography.

---

## Requirements

### Requirement 1: Application Theme & Typography

**User Story:** As a developer, I want a consistent Material 3 theme with Teal/Emerald branding and Google Fonts typography, so that all screens share a cohesive visual identity.

#### Acceptance Criteria

1. THE App SHALL apply a `ThemeData` configured with `useMaterial3: true` and `ColorScheme.fromSeed` using a Teal/Emerald primary seed color (`Color(0xFF00897B)` or equivalent).
2. THE App SHALL apply Google Fonts (Inter or Poppins) as the default `textTheme` via the `google_fonts` package.
3. THE AppTheme SHALL define a global `borderRadius` constant of 16–20 logical pixels used consistently across card and container widgets.

---

### Requirement 2: GoRouter Configuration with StatefulShellRoute

**User Story:** As a user, I want to navigate between the four main sections of the app using a bottom bar, so that I can quickly switch contexts without losing my place in each tab.

#### Acceptance Criteria

1. THE Router SHALL be configured as a `GoRouter` instance provided via a Riverpod `Provider` and consumed by the App widget.
2. THE Router SHALL define a `StatefulShellRoute.indexedStack` containing 4 branch routes: `/dashboard`, `/transactions`, `/savings`, and `/agendas`.
3. WHEN the app launches, THE Router SHALL navigate to `/dashboard` as the initial location.
4. WHEN the user taps a BottomNavBar destination, THE Router SHALL navigate to the corresponding branch route.
5. WHILE the user is on any tab, THE Shell SHALL preserve the navigation state of each branch so that returning to a tab restores its previous scroll position and sub-route.
6. IF a route path is not matched, THEN THE Router SHALL redirect the user to `/dashboard`.

---

### Requirement 3: Bottom Navigation Bar Shell

**User Story:** As a user, I want a persistent bottom navigation bar visible on all main screens, so that I can always see and switch between the four main sections.

#### Acceptance Criteria

1. THE Shell SHALL render a Material 3 `NavigationBar` widget at the bottom of the screen on all 4 main tab routes.
2. THE BottomNavBar SHALL contain exactly 4 `NavigationDestination` items in this order: Dashboard (icon: `home`), Transactions (icon: `receipt_long`), Savings (icon: `savings`), Agendas (icon: `calendar_month`).
3. WHEN a destination is active, THE BottomNavBar SHALL visually indicate the selected state using the Material 3 indicator style.
4. THE BottomNavBar SHALL display a label beneath each icon.

---

### Requirement 4: Dashboard Screen — App Bar

**User Story:** As a user, I want to see a personalized greeting and access my profile from the dashboard, so that the app feels personal and profile navigation is always reachable.

#### Acceptance Criteria

1. THE DashboardScreen SHALL render a top `AppBar` (or `SliverAppBar`) with a greeting text in the format "Hello, [Username]!" using the display name of the currently authenticated user (placeholder string "User" when no auth context is available).
2. THE DashboardScreen AppBar SHALL display a circular `CircleAvatar` as a trailing action that represents the user's profile.
3. WHEN the user taps the profile avatar, THE DashboardScreen SHALL navigate to a profile route (placeholder navigation action is acceptable at this stage).

---

### Requirement 5: Dashboard Screen — Hero Balance Card

**User Story:** As a user, I want to see my total balance prominently at the top of the dashboard, so that I have an immediate overview of my financial position.

#### Acceptance Criteria

1. THE DashboardScreen SHALL render a HeroCard as the first content element below the AppBar.
2. THE HeroCard SHALL display the label "Total Balance" and a formatted currency amount (placeholder value acceptable at this stage).
3. THE HeroCard SHALL have a gradient background transitioning from Teal (`Color(0xFF00897B)`) to Dark Green (`Color(0xFF1B5E20)`), applied via a `BoxDecoration` with `LinearGradient`.
4. THE HeroCard SHALL have a `borderRadius` of 20 logical pixels and a minimum height of 160 logical pixels.
5. THE HeroCard SHALL display balance text in white with a font size of at least 28sp and `FontWeight.bold`.

---

### Requirement 6: Dashboard Screen — Quick Actions Row

**User Story:** As a user, I want one-tap shortcuts for the most common actions on the dashboard, so that I can quickly add income, expenses, or agenda items without deep navigation.

#### Acceptance Criteria

1. THE DashboardScreen SHALL render a QuickActions row below the HeroCard containing exactly 3 action items: "Add Income", "Add Expense", and "Add Agenda".
2. EACH QuickActions item SHALL display a distinct icon and a short label beneath it.
3. THE QuickActions items SHALL use the following icons respectively: `add_circle` (or `arrow_upward`) for Add Income, `remove_circle` (or `arrow_downward`) for Add Expense, and `event` (or `calendar_today`) for Add Agenda.
4. WHEN the user taps a QuickActions item, THE DashboardScreen SHALL invoke the corresponding action callback (navigation to the relevant creation screen; placeholder action acceptable at this stage).

---

### Requirement 7: Dashboard Screen — Recent Transactions Section

**User Story:** As a user, I want to see my most recent transactions on the dashboard, so that I can quickly review recent financial activity without navigating away.

#### Acceptance Criteria

1. THE DashboardScreen SHALL render a RecentTransactions section below the QuickActions row with a section header labeled "Recent Transactions".
2. THE RecentTransactions section SHALL display a non-scrollable `ListView` (shrinkWrap) of at least 3 placeholder Transaction items.
3. EACH Transaction item SHALL display a title, a formatted amount (positive amounts in green, negative amounts in red), a category icon, and a date string.
4. THE RecentTransactions section SHALL include a "See All" text button that navigates to the TransactionsScreen (placeholder navigation acceptable at this stage).
5. IF the transaction list is empty, THEN THE DashboardScreen SHALL display an empty-state message: "No recent transactions."

---

### Requirement 8: Placeholder Tab Screens

**User Story:** As a developer, I want placeholder screens for Transactions, Savings, and Agendas tabs, so that the router is fully functional and each tab renders without errors while full screens are built in later steps.

#### Acceptance Criteria

1. THE TransactionsScreen SHALL render a `Scaffold` with an `AppBar` titled "Transactions" and a centered placeholder text body.
2. THE SavingsScreen SHALL render a `Scaffold` with an `AppBar` titled "Savings" and a centered placeholder text body.
3. THE AgendasScreen SHALL render a `Scaffold` with an `AppBar` titled "Agendas" and a centered placeholder text body.
4. EACH placeholder screen SHALL be implemented as a `ConsumerWidget` to support future Riverpod integration.
