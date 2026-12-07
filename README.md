# Dayn — دين

A small ledger for money between people: who owes you, who you owe, and by how much.

## What it does

- Record an amount with a name, which way it went (they owe you, or you owe them), an optional note and the date.
- Each person's entries add up into one balance, and the list is ordered by the size of the balance whichever way it goes.
- Two running totals at the top: what people owe you, and what you owe.
- Tap a person to see their entries, delete one, or mark the whole thing settled.
- Amounts are kept in piastres as whole numbers, so the totals never drift the way decimals do.
- The ledger is saved on the device with `shared_preferences`.

## Built with

Flutter and Dart. The rules live in `lib/logic/ledger.dart` so they can be tested without the UI: reading amounts in and writing them out, the per-person balance, the ordering, the two totals, deleting an entry and settling up with one person.

```
lib/main.dart                  the app and the right-to-left wrapper
lib/logic/ledger.dart          entries, amounts, balances, totals
lib/screens/home_screen.dart   the balances, the add dialog, one person's entries
test/ledger_test.dart          tests for the rules
```

## Running it

```
flutter test
flutter run -d chrome
```
