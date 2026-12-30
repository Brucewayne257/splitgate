import 'package:flutter_test/flutter_test.dart';
import 'package:splitgate/models/models.dart';
import 'package:splitgate/utils/balance_calculator.dart';

void main() {
  test('Computes net balances and simplifies group debts', () {
    final members = [
      const GroupMember(email: 'alice@test.com', name: 'Alice'),
      const GroupMember(email: 'bob@test.com', name: 'Bob'),
      const GroupMember(email: 'charlie@test.com', name: 'Charlie'),
    ];

    final expenses = [
      ExpenseModel(
        id: '1',
        groupId: 'g1',
        title: 'Airport Cab',
        amount: 300,
        paidByEmail: 'alice@test.com',
        splitType: 'equal',
        splits: {
          'alice@test.com': 100,
          'bob@test.com': 100,
          'charlie@test.com': 100,
        },
        isSettlement: false,
        createdAt: DateTime(2026, 12, 30),
      ),
    ];

    final balances = BalanceCalculator.computeNetBalances(
      members: members,
      expenses: expenses,
    );

    expect(balances['alice@test.com'], 200.0);
    expect(balances['bob@test.com'], -100.0);
    expect(balances['charlie@test.com'], -100.0);

    final transfers = BalanceCalculator.simplifyDebts(balances);
    expect(transfers.length, 2);
    expect(transfers.every((t) => t.toEmail == 'alice@test.com'), true);
    expect(transfers.every((t) => t.amount == 100.0), true);
  });
}