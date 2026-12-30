# ✈️ SplitGate — Airport-Themed Expense Splitter

SplitGate is a cross-platform Flutter & Firebase expense-splitting app built with **Cubit/Bloc** state management. Designed around an airport terminal and boarding pass experience, it lets roommates and travel groups track shared costs, simplify debts, monitor weekly/monthly spending limits, and manage settlement deadlines.

## 🚀 Try It Live

* **Live Web App:** [https://splitgate-app.web.app](https://splitgate-app.web.app)
* **Android APK Download:** [Download SplitGate v1.0.0 APK](https://github.com/Brucewayne257/splitgate/releases/latest)
* **Repository:** [https://github.com/Brucewayne257/splitgate](https://github.com/Brucewayne257/splitgate)

> **Quick Test:** Sign up with any email/password, create a flight (group), or tap the top-right scanner icon to self-join an existing flight using its **Flight ID** (e.g., `SG-4829`) and **Boarding Passcode**.

---

## ✨ Key Features

### Core & Bonus Requirements
* **Firebase Authentication:** Email/password sign-up and login with a runway-to-clouds takeoff transition animation.
* **Real-Time Groups & Self-Join:** Create groups ("Flights") with auto-generated Flight IDs, Gates, and Boarding Passcodes so teammates can self-join anytime.
* **Equal & Custom Splits:** 3-step check-in flow (`Details → Split Mode → Boarding Manifest`) supporting equal splits and validated custom amounts.
* **Net Balances & Balance Simplification:** Real-time per-member net balances and a greedy **Min-Cash-Flow** algorithm that reduces group debts to the minimum number of transfers.
* **Settlement Recording & History:** One-tap debt settlement, chronological transaction manifest with baggage categories, delete support, and one-tap chat summary export.

### Additional Features
* **Spend Radar:** Animated weekly (7-day) and monthly (6-month) spending charts with category breakdowns and inbuilt **Weekly/Monthly Fuel Limits** synced to Firestore.
* **Flight Schedule Calendar:** Interactive monthly calendar tracking group settlement deadlines and individual expense due dates.
* **Day Terminal & Night Runway Themes:** Seamless toggle between Light mode and pure-black OLED Dark mode.

---

## 🏗️ Architecture (Cubit / Bloc + Firebase)

```text
lib/
├── main.dart                     # MultiBlocProvider + AuthGate + Takeoff Transition
├── theme/app_theme.dart          # Day Terminal (Light) & Night Runway (OLED Dark)
├── models/models.dart            # GroupModel, ExpenseModel, SimplifiedTransfer, UserLimits
├── utils/balance_calculator.dart # Net balance computation + Min-Cash-Flow simplification
├── cubits/
│   ├── auth_cubit.dart           # Firebase Auth state & check-in/sign-out
│   ├── group_cubit.dart          # Real-time Firestore groups & Flight ID/Passcode self-join
│   ├── expense_cubit.dart        # Expenses, settlements, balances & debt simplification
│   ├── analytics_cubit.dart      # Cross-group weekly/monthly telemetry & spending limits
│   └── theme_cubit.dart          # Light/Dark theme state
├── widgets/boarding_pass_card.dart
└── screens/                      # Auth, Takeoff, Terminal, Radar, Schedule, Detail, Add Expense, Settings