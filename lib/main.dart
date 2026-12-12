import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

void main() => runApp(const RegistroApp());

class RegistroApp extends StatelessWidget {
  const RegistroApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Registro Diario',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1769C2)),
          scaffoldBackgroundColor: const Color(0xFFF2F5FA),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        home: const HomePage(),
      );
}

class Entry {
  Entry({
    required this.person,
    required this.concept,
    required this.reference,
    required this.amount,
    required this.shift,
    required this.date,
  });

  final String person, concept, reference, shift, date;
  final double amount;

  Map<String, dynamic> toJson() => {
        'person': person,
        'concept': concept,
        'reference': reference,
        'amount': amount,
        'shift': shift,
        'date': date,
      };

  factory Entry.fromJson(Map<String, dynamic> json) => Entry(
        person: json['person'] ?? '',
        concept: json['concept'] ?? '',
        reference: json['reference'] ?? '',
        amount: (json['amount'] as num).toDouble(),
        shift: json['shift'] ?? 'MAÑANA',
        date: json['date'] ?? '',
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String shift = 'MAÑANA';
  List<Entry> entries = [];

  final person = TextEditingController();
  final concept = TextEditingController();
  final reference = TextEditingController();
  final amount = TextEditingController();
  final money = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    person.dispose();
    concept.dispose();
    reference.dispose();
    amount.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('entries') ?? '[]';
    final all = (jsonDecode(raw) as List)
        .map((item) => Entry.fromJson(item as Map<String, dynamic>))
        .toList();
    if (mounted) setState(() => entries = all);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'entries',
      jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    );
  }

  String get today => DateFormat('yyyy-MM-dd').format(DateTime.now());

  List<Entry> get visible => entries
      .where((entry) => entry.shift == shift && entry.date == today)
      .toList();

  double get total =>
      visible.fold(0, (sum, entry) => sum + entry.amount);

  Future<void> addEntry() async {
    final value = double.tryParse(amount.text.replaceAll(',', '.'));
    if (person.text.trim().isEmpty ||
        reference.text.trim().isEmpty ||
        value == null ||
        value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Completa persona, referencia e importe válido.'),
        ),
      );
      return;
    }

    setState(() {
      entries.insert(
        0,
        Entry(
          person: person.text.trim(),
          concept: concept.text.trim(),
          reference: reference.text.trim(),
          amount: value,
          shift: shift,
          date: today,
        ),
      );
    });

    await _save();
    person.clear();
    concept.clear();
    reference.clear();
    amount.clear();
    if (mounted) FocusScope.of(context).unfocus();
  }

  Future<void> shareSummary() async {
    if (visible.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Todavía no hay registros en este turno.')),
      );
      return;
    }

    final lines = visible
        .map((entry) => '${entry.reference}  -  ${money.format(entry.amount)}')
        .join('\n');
    final message = 'RESUMEN ADMINISTRATIVO\n'
        'TURNO: $shift\n'
        'FECHA: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}\n\n'
        '$lines\n\n'
        'TOTAL: ${money.format(total)}';

    await Share.share(message, subject: 'Resumen $shift');
  }

  Future<void> removeEntry(Entry entry) async {
    setState(() => entries.remove(entry));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('dd/MM/yyyy').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'REGISTRO DIARIO',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF102A50),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF102A50), Color(0xFF1769C2)],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: [
                  const Text(
                    'CONTROL DE REGISTROS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(date, style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _shiftButton(
                          'MAÑANA',
                          Icons.wb_sunny_outlined,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _shiftButton('TARDE', Icons.wb_twilight),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'NUEVO REGISTRO',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: person,
              decoration: const InputDecoration(
                labelText: 'Nombre de la persona',
              ),
            ),
            const SizedBox(height: 9),
            TextField(
              controller: concept,
              decoration: const InputDecoration(
                labelText: 'Concepto o descripción',
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: reference,
                    decoration: const InputDecoration(
                      labelText: 'Código o referencia',
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                SizedBox(
                  width: 125,
                  child: TextField(
                    controller: amount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Importe \),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: addEntry,
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('GUARDAR REGISTRO'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1769C2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'REGISTROS · $shift',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '${visible.length} entradas',
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (visible.isEmpty)
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text(
                    'No hay registros en este turno todavía.',
                    style: TextStyle(color: Colors.black54),
                  ),
                ),
              )
            else
              ...visible.map(
                (entry) => Card(
                  color: Colors.white,
                  elevation: 0,
                  child: ListTile(
                    title: Text(
                      '${entry.reference}  ·  ${money.format(entry.amount)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${entry.person}${entry.concept.isEmpty ? '' : ' • ${entry.concept}'}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => removeEntry(entry),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF102A50),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOTAL DEL TURNO',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Resumen actual',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    money.format(total),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: shareSummary,
                icon: const Icon(Icons.share),
                label: const Text('COMPARTIR RESUMEN'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF16834A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Herramienta de registro administrativo para movimientos y cobros permitidos. El resumen compartido contiene solo referencias e importes.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shiftButton(String label, IconData icon) {
    final selected = shift == label;
    return InkWell(
      onTap: () => setState(() => shift = label),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.white.withOpacity(.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withOpacity(selected ? 1 : .25),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected ? const Color(0xFF102A50) : Colors.white,
              size: 19,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: selected ? const Color(0xFF102A50) : Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: addEntry,
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('GUARDAR REGISTRO'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1769C2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'REGISTROS · $shift',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '${visible.length} entradas',
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (visible.isEmpty)
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text(
                    'No hay registros en este turno todavía.',
                    style: TextStyle(color: Colors.black54),
                  ),
                ),
              )
            else
              ...visible.map(
                (entry) => Card(
                  color: Colors.white,
                  elevation: 0,
                  child: ListTile(
                    title: Text(
                      '${entry.reference}  ·  ${money.format(entry.amount)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${entry.person}${entry.concept.isEmpty ? '' : ' • ${entry.concept}'}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => removeEntry(entry),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF102A50),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOTAL DEL TURNO',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Resumen actual',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    money.format(total),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: shareSummary,
                icon: const Icon(Icons.share),
                label: const Text('COMPARTIR RESUMEN'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF16834A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Herramienta de registro administrativo para movimientos y cobros permitidos. El resumen compartido contiene solo referencias e importes.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shiftButton(String label, IconData icon) {
    final selected = shift == label;
    return InkWell(
      onTap: () => setState(() => shift = label),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.white.withOpacity(.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withOpacity(selected ? 1 : .25),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected ? const Color(0xFF102A50) : Colors.white,
              size: 19,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: selected ? const Color(0xFF102A50) : Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
