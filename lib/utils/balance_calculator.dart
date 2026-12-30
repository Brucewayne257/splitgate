import 'dart:math';
import '../models/models.dart';

class BalanceCalculator {
  /// Positive = member is owed money; Negative = member owes money.
  /// Settlements naturally cancel debts using the same formula:
  /// If Alice pays Bob ₹500 to settle, paidBy = Alice (+500), splits = {Bob: 500} (-500).
  static Map<String, double> computeNetBalances({
    required List<GroupMember> members,
    required List<ExpenseModel> expenses,
  }) {
    final Map<String, double> balances = {
      for (final m in members) m.email: 0.0,
    };

    for (final exp in expenses) {
      balances[exp.paidByEmail] = (balances[exp.paidByEmail] ?? 0.0) + exp.amount;
      exp.splits.forEach((email, share) {
        balances[email] = (balances[email] ?? 0.0) - share;
      });
    }

    // Normalize floating-point dust
    return balances.map((k, v) => MapEntry(k, double.parse(v.toStringAsFixed(2))));
  }

  /// Greedy Min-Cash-Flow algorithm: reduces complex group debts to the minimum transfers.
  static List<SimplifiedTransfer> simplifyDebts(Map<String, double> netBalances) {
    final creditors = <MapEntry<String, double>>[];
    final debtors = <MapEntry<String, double>>[];

    netBalances.forEach((email, amount) {
      if (amount > 0.01) {
        creditors.add(MapEntry(email, amount));
      } else if (amount < -0.01) {
        debtors.add(MapEntry(email, -amount)); // store positive owed magnitude
      }
    });

    creditors.sort((a, b) => b.value.compareTo(a.value));
    debtors.sort((a, b) => b.value.compareTo(a.value));

    final transfers = <SimplifiedTransfer>[];
    int i = 0;
    int j = 0;

    while (i < debtors.length && j < creditors.length) {
      final debtor = debtors[i];
      final creditor = creditors[j];
      final settleAmt = min(debtor.value, creditor.value);

      if (settleAmt > 0.01) {
        transfers.add(
          SimplifiedTransfer(
            fromEmail: debtor.key,
            toEmail: creditor.key,
            amount: double.parse(settleAmt.toStringAsFixed(2)),
          ),
        );
      }

      final remDebtor = debtor.value - settleAmt;
      final remCreditor = creditor.value - settleAmt;

      debtors[i] = MapEntry(debtor.key, remDebtor);
      creditors[j] = MapEntry(creditor.key, remCreditor);

      if (remDebtor <= 0.01) i++;
      if (remCreditor <= 0.01) j++;
    }

    return transfers;
  }
}