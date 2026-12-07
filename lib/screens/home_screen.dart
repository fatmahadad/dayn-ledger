import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/ledger.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String storageKey = 'dayn.ledger.v1';

  Ledger _ledger = Ledger();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(storageKey);
    Ledger loaded = Ledger();
    if (raw != null && raw.isNotEmpty) {
      try {
        loaded = Ledger.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        loaded = Ledger();
      }
    }
    if (!mounted) return;
    setState(() {
      _ledger = loaded;
      _loading = false;
    });
  }

  Future<void> _save(Ledger ledger) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(ledger.toJson()));
    if (!mounted) return;
    setState(() => _ledger = ledger);
  }

  Future<void> _addEntry() async {
    final TextEditingController person = TextEditingController();
    final TextEditingController amount = TextEditingController();
    final TextEditingController note = TextEditingController();
    Direction direction = Direction.lent;

    final Entry? created = await showDialog<Entry>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, void Function(void Function()) setLocal) {
            return AlertDialog(
              title: const Text('قيد جديد'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextField(
                      controller: person,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'الاسم',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amount,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'المبلغ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<Direction>(
                      segments: const <ButtonSegment<Direction>>[
                        ButtonSegment<Direction>(
                            value: Direction.lent, label: Text('ليك عنده')),
                        ButtonSegment<Direction>(
                            value: Direction.borrowed, label: Text('عليك له')),
                      ],
                      selected: <Direction>{direction},
                      onSelectionChanged: (Set<Direction> picked) =>
                          setLocal(() => direction = picked.first),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: note,
                      decoration: const InputDecoration(
                        labelText: 'ملاحظة (اختياري)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () {
                    final String name = person.text.trim();
                    final int piastres = parseAmount(amount.text);
                    if (name.isEmpty || piastres <= 0) return;
                    Navigator.of(context).pop(Entry(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      person: name,
                      direction: direction,
                      piastres: piastres,
                      day: DateTime.now(),
                      note: note.text.trim(),
                    ));
                  },
                  child: const Text('حفظ'),
                ),
              ],
            );
          },
        );
      },
    );
    if (created == null) return;
    await _save(_ledger.add(created));
  }

  Future<void> _openPerson(String person) async {
    final List<Entry> mine = _ledger.entries
        .where((Entry e) => e.person == person)
        .toList()
      ..sort((Entry a, Entry b) => b.day.compareTo(a.day));
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(person),
          content: SizedBox(
            width: 360,
            child: ListView(
              shrinkWrap: true,
              children: <Widget>[
                for (final Entry entry in mine)
                  ListTile(
                    dense: true,
                    title: Text(
                        '${formatAmount(entry.piastres)} · ${entry.direction == Direction.lent ? 'ليك عنده' : 'عليك له'}'),
                    subtitle: Text(
                        '${entry.day.day}/${entry.day.month}/${entry.day.year}${entry.note.isEmpty ? '' : ' · ${entry.note}'}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () {
                        Navigator.of(context).pop();
                        _save(_ledger.remove(entry.id));
                      },
                    ),
                  ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _save(_ledger.clearPerson(person));
              },
              child: const Text('تمت التسوية'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('قفل'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<PersonBalance> rows = _ledger.bySize();

    return Scaffold(
      appBar: AppBar(title: const Text('دين')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addEntry,
        icon: const Icon(Icons.add),
        label: const Text('قيد جديد'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: <Widget>[
                Card(
                  elevation: 0,
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text('ليك عند الناس ${formatAmount(_ledger.totalOwedToMe)}',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(color: theme.colorScheme.primary)),
                        const SizedBox(height: 6),
                        Text('عليك للناس ${formatAmount(_ledger.totalIOwe)}',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(color: theme.colorScheme.error)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                if (rows.isEmpty)
                  Text(
                    'لسه مفيش قيود. سجلي أي فلوس بينك وبين حد، ودين يفضل فاكرلك مين ليه عندك ومين ليك عنده.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  )
                else
                  ...rows.map(
                    (PersonBalance row) => Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 10),
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.4),
                      child: ListTile(
                        title: Text(row.person),
                        subtitle: Text(row.owesMe ? 'ليك عنده' : 'عليك له'),
                        trailing: Text(
                          formatAmount(row.piastres.abs()),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: row.owesMe
                                ? theme.colorScheme.primary
                                : theme.colorScheme.error,
                          ),
                        ),
                        onTap: () => _openPerson(row.person),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
