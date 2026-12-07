/// The rules for a small money ledger: entries in and out, and what each
/// person's balance comes to. Money is kept in piastres, whole numbers only,
/// so the totals never drift.
library;

DateTime dateOnly(DateTime day) => DateTime(day.year, day.month, day.day);

/// Which way the money went. [lent] is money you gave out, so they owe you.
/// [borrowed] is money you took, so you owe them.
enum Direction { lent, borrowed }

/// Reads "150", "150.5" or "150.55" into piastres. Anything it cannot read
/// comes back as zero.
int parseAmount(String raw) {
  final String text = raw.trim().replaceAll(',', '');
  if (text.isEmpty) return 0;
  final List<String> parts = text.split('.');
  if (parts.length > 2) return 0;
  final int? pounds = int.tryParse(parts[0].isEmpty ? '0' : parts[0]);
  if (pounds == null || pounds < 0) return 0;
  int piastres = 0;
  if (parts.length == 2 && parts[1].isNotEmpty) {
    String frac = parts[1];
    if (frac.length > 2) frac = frac.substring(0, 2);
    frac = frac.padRight(2, '0');
    final int? parsed = int.tryParse(frac);
    if (parsed == null) return 0;
    piastres = parsed;
  }
  return pounds * 100 + piastres;
}

/// Writes piastres back out: 15000 is "150", 15050 is "150.50".
String formatAmount(int piastres) {
  final String sign = piastres < 0 ? '-' : '';
  final int abs = piastres.abs();
  final int pounds = abs ~/ 100;
  final int rest = abs % 100;
  if (rest == 0) return '$sign$pounds';
  return '$sign$pounds.${rest.toString().padLeft(2, '0')}';
}

class Entry {
  Entry({
    required this.id,
    required this.person,
    required this.direction,
    required this.piastres,
    required DateTime day,
    this.note = '',
  }) : day = dateOnly(day);

  final String id;
  final String person;
  final Direction direction;
  final int piastres;
  final DateTime day;
  final String note;

  int get signed => direction == Direction.lent ? piastres : -piastres;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'person': person,
        'direction': direction.name,
        'piastres': piastres,
        'day': day.toIso8601String(),
        'note': note,
      };

  static Entry fromJson(Map<String, dynamic> json) => Entry(
        id: json['id'] as String,
        person: json['person'] as String,
        direction: Direction.values.firstWhere(
          (Direction d) => d.name == json['direction'],
          orElse: () => Direction.lent,
        ),
        piastres: json['piastres'] as int,
        day: DateTime.parse(json['day'] as String),
        note: (json['note'] as String?) ?? '',
      );
}

class PersonBalance {
  PersonBalance({required this.person, required this.piastres});

  final String person;
  final int piastres;

  bool get owesMe => piastres > 0;
}

class Ledger {
  Ledger({List<Entry> entries = const <Entry>[]})
      : entries = List<Entry>.unmodifiable(entries);

  final List<Entry> entries;

  /// Net position per person: positive means they owe you, negative means you
  /// owe them. People who come out even are left out.
  Map<String, int> balances() {
    final Map<String, int> totals = <String, int>{};
    for (final Entry entry in entries) {
      totals[entry.person] = (totals[entry.person] ?? 0) + entry.signed;
    }
    totals.removeWhere((String _, int value) => value == 0);
    return totals;
  }

  /// Biggest balance first, whichever way it goes.
  List<PersonBalance> bySize() {
    final List<PersonBalance> list = <PersonBalance>[
      for (final MapEntry<String, int> row in balances().entries)
        PersonBalance(person: row.key, piastres: row.value),
    ];
    list.sort((PersonBalance a, PersonBalance b) {
      final int bySize = b.piastres.abs().compareTo(a.piastres.abs());
      if (bySize != 0) return bySize;
      return a.person.compareTo(b.person);
    });
    return list;
  }

  int get totalOwedToMe => balances()
      .values
      .where((int value) => value > 0)
      .fold<int>(0, (int sum, int value) => sum + value);

  int get totalIOwe => balances()
      .values
      .where((int value) => value < 0)
      .fold<int>(0, (int sum, int value) => sum + -value);

  Ledger add(Entry entry) => Ledger(entries: <Entry>[...entries, entry]);

  Ledger remove(String id) =>
      Ledger(entries: entries.where((Entry e) => e.id != id).toList());

  /// Everything with one person wiped out, for when you have settled up.
  Ledger clearPerson(String person) => Ledger(
        entries: entries.where((Entry e) => e.person != person).toList(),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'entries': <Map<String, dynamic>>[
          for (final Entry entry in entries) entry.toJson(),
        ],
      };

  static Ledger fromJson(Map<String, dynamic> json) {
    final List<dynamic> rows = (json['entries'] as List<dynamic>?) ?? <dynamic>[];
    return Ledger(
      entries: <Entry>[
        for (final dynamic row in rows) Entry.fromJson(row as Map<String, dynamic>),
      ],
    );
  }
}
