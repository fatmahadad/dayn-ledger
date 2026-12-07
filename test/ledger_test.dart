import 'package:dayn_ledger/logic/ledger.dart';
import 'package:flutter_test/flutter_test.dart';

Entry entry({
  String id = 'e1',
  String person = 'أحمد',
  Direction direction = Direction.lent,
  int piastres = 10000,
  DateTime? day,
}) =>
    Entry(
      id: id,
      person: person,
      direction: direction,
      piastres: piastres,
      day: day ?? DateTime(2026, 12, 1),
    );

void main() {
  test('an amount reads as piastres', () {
    expect(parseAmount('150'), 15000);
    expect(parseAmount('150.5'), 15050);
    expect(parseAmount('150.55'), 15055);
    expect(parseAmount('0.05'), 5);
    expect(parseAmount(' 1,200.25 '), 120025);
  });

  test('an amount it cannot read comes back as zero', () {
    expect(parseAmount(''), 0);
    expect(parseAmount('abc'), 0);
    expect(parseAmount('1.2.3'), 0);
    expect(parseAmount('-5'), 0);
  });

  test('piastres read back as pounds', () {
    expect(formatAmount(15000), '150');
    expect(formatAmount(15050), '150.50');
    expect(formatAmount(5), '0.05');
    expect(formatAmount(120025), '1200.25');
  });

  test('money lent makes them owe you, money borrowed makes you owe them', () {
    final Ledger ledger = Ledger(entries: <Entry>[
      entry(id: 'a', piastres: 20000, direction: Direction.lent),
      entry(id: 'b', piastres: 5000, direction: Direction.borrowed),
    ]);
    expect(ledger.balances()['أحمد'], 15000);
  });

  test('a person who comes out even drops off the list', () {
    final Ledger ledger = Ledger(entries: <Entry>[
      entry(id: 'a', piastres: 10000, direction: Direction.lent),
      entry(id: 'b', piastres: 10000, direction: Direction.borrowed),
    ]);
    expect(ledger.balances(), isEmpty);
  });

  test('balances are ordered by size, whichever way they go', () {
    final Ledger ledger = Ledger(entries: <Entry>[
      entry(id: 'a', person: 'أحمد', piastres: 5000),
      entry(id: 'b', person: 'منى', piastres: 90000),
      entry(id: 'c', person: 'سامي', piastres: 30000, direction: Direction.borrowed),
    ]);
    expect(ledger.bySize().map((PersonBalance b) => b.person).toList(),
        <String>['منى', 'سامي', 'أحمد']);
    expect(ledger.bySize().first.owesMe, isTrue);
    expect(ledger.bySize()[1].owesMe, isFalse);
  });

  test('the totals split what is owed to you from what you owe', () {
    final Ledger ledger = Ledger(entries: <Entry>[
      entry(id: 'a', person: 'أحمد', piastres: 40000),
      entry(id: 'b', person: 'منى', piastres: 15000),
      entry(id: 'c', person: 'سامي', piastres: 25000, direction: Direction.borrowed),
    ]);
    expect(ledger.totalOwedToMe, 55000);
    expect(ledger.totalIOwe, 25000);
  });

  test('adding and removing leaves the old ledger alone', () {
    final Ledger empty = Ledger();
    final Ledger one = empty.add(entry());
    expect(empty.entries.length, 0);
    expect(one.entries.length, 1);
    expect(one.remove('e1').entries.length, 0);
  });

  test('settling up clears only that person', () {
    final Ledger ledger = Ledger(entries: <Entry>[
      entry(id: 'a', person: 'أحمد'),
      entry(id: 'b', person: 'منى'),
    ]);
    final Ledger settled = ledger.clearPerson('أحمد');
    expect(settled.entries.length, 1);
    expect(settled.balances().keys.toList(), <String>['منى']);
  });

  test('a ledger survives a round trip through json', () {
    final Ledger ledger = Ledger(entries: <Entry>[
      entry(id: 'a', piastres: 12345, direction: Direction.borrowed),
      entry(id: 'b', person: 'منى', piastres: 900),
    ]);
    final Ledger back = Ledger.fromJson(ledger.toJson());
    expect(back.entries.length, 2);
    expect(back.entries.first.piastres, 12345);
    expect(back.entries.first.direction, Direction.borrowed);
    expect(back.entries.last.person, 'منى');
    expect(back.entries.last.day, DateTime(2026, 12, 1));
  });
}
