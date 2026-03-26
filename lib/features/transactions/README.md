# Transactions Feature

The Transactions feature handles the display and management of payment history.

## Responsibilities
- **History Display**: Shows a complete list of all detected transactions.
- **Data Access**: Interfaces with the local Hive database to retrieve transaction records.

## Components
- **TransactionsScreen**: The main list view.
- **TransactionCard**: A reusable widget for displaying transaction details.
- **TransactionsBloc**: Manages the loading state and data retrieval for the list.

## Data Model
- **TransactionModel**: Represents a single payment event with fields:
  - `id`: Unique identifier
  - `amount`: Double value
  - `senderName`: String
  - `appName`: String (Source)
  - `timestamp`: DateTime
