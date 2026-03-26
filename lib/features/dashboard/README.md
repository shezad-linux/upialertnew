# Dashboard Feature

The Dashboard feature serves as the home screen of the AlertPay application.

## Responsibilities
- Display daily financial statistics (Today's Income).
- Show the status of the background listening service.
- List the most recent transactions for quick access.

## Components
- **DashboardScreen**: The main UI widget.
- **StatsWidget**: Displays the summary cards.
- **RecentTransactions**: Displays a limited list of recent payments.

## State Management
- **DashboardBloc**: Handles `LoadDashboardData` events to fetch stats and transactions.
