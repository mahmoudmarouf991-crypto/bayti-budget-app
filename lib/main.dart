import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const BudgetApp());

class Cat {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final List<String> subs;
  const Cat(this.id, this.name, this.icon, this.color, this.subs);
}

const cats = <Cat>[
  Cat('fixed', 'ثابتة', Icons.home_rounded, Color(0xFF1E6F5C),
      ['إيجار / قسط', 'كهرباء', 'مياه', 'غاز', 'إنترنت', 'موبايل', 'اشتراكات', 'أخرى']),
  Cat('food', 'أكل وبيت', Icons.shopping_basket_rounded, Color(0xFF16A085),
      ['سوبرماركت', 'خضار وفاكهة', 'لحوم وفراخ', 'منظفات', 'أدوات منزلية', 'صيانة', 'أخرى']),
  Cat('transport', 'مواصلات', Icons.directions_car_rounded, Color(0xFF2F6DB5),
      ['بنزين', 'مترو وميني باص', 'أوبر', 'صيانة عربية', 'أخرى']),
  Cat('clothes', 'ملابس وشوزات', Icons.checkroom_rounded, Color(0xFF795548),
      ['هدوم', 'شوزات', 'شنط', 'إكسسوارات', 'أخرى']),
  Cat('health', 'صحة ورياضة', Icons.fitness_center_rounded, Color(0xFFE91E63),
      ['جيم', 'دكتور', 'أدوية', 'مكملات', 'أخرى']),
  Cat('social', 'اجتماعيات ومجاملات', Icons.groups_rounded, Color(0xFFC0392B),
      ['فرح', 'عزاء', 'هدية', 'عيدية', 'نقوط', 'عزومة', 'أخرى']),
  Cat('luxury', 'رفاهيات', Icons.diamond_rounded, Color(0xFF8E44AD),
      ['إلكترونيات', 'كوافير', 'اشتراكات ترفيه', 'تسوق', 'أخرى']),
  Cat('outing', 'فسح', Icons.beach_access_rounded, Color(0xFFE67E22),
      ['مطاعم', 'كافيهات', 'سينما', 'سفر ورحلات', 'أخرى']),
  Cat('edu', 'تعليم وتطوير', Icons.school_rounded, Color(0xFF3F51B5),
      ['كورسات', 'كتب', 'مصاريف مدارس', 'أخرى']),
];

// ترحيل بيانات النسخة القديمة (فئة "متغيرة") للفئات الجديدة
const _oldSubToCat = {
  'أكل وسوبر ماركت': 'food',
  'مواصلات / بنزين': 'transport',
  'علاج وأدوية': 'health',
  'ملابس': 'clothes',
  'صيانة': 'food',
};

Cat catOf(String id) => cats.firstWhere((c) => c.id == id,
    orElse: () => cats[1]);

class Expense {
  final String id;
  final String cat;
  final String sub;
  final double amount;
  final String note;
  final DateTime date;
  Expense(this.id, this.cat, this.sub, this.amount, this.note, this.date);

  Map<String, dynamic> toJson() => {
        'id': id,
        'cat': cat,
        'sub': sub,
        'amount': amount,
        'note': note,
        'date': date.toIso8601String(),
      };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        j['id'] as String,
        j['cat'] == 'variable'
            ? (_oldSubToCat[j['sub']] ?? 'food')
            : j['cat'] as String,
        j['sub'] as String,
        (j['amount'] as num).toDouble(),
        j['note'] as String,
        DateTime.parse(j['date'] as String),
      );
}

String money(double v) {
  final s = v.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}$b ج.م';
}

const monthNames = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];

class BudgetApp extends StatelessWidget {
  const BudgetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ميزانية البيت',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1E6F5C),
        scaffoldBackgroundColor: const Color(0xFFF6F7F5),
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Expense> expenses = [];
  double income = 0;
  Map<String, double> limits = {};
  late DateTime month;
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    month = DateTime(n.year, n.month);
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('expenses');
    if (raw != null) {
      expenses = (jsonDecode(raw) as List)
          .map((e) => Expense.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    income = p.getDouble('income') ?? 0;
    final lr = p.getString('limits');
    if (lr != null) {
      limits = (jsonDecode(lr) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toDouble()));
      if (limits.containsKey('variable')) {
        limits['food'] = limits.remove('variable')!;
      }
    }
    setState(() => loaded = true);
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('expenses', jsonEncode(expenses.map((e) => e.toJson()).toList()));
    await p.setDouble('income', income);
    await p.setString('limits', jsonEncode(limits));
  }

  List<Expense> get monthExpenses {
    final list = expenses
        .where((e) => e.date.year == month.year && e.date.month == month.month)
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  double spent(String cat) =>
      monthExpenses.where((e) => e.cat == cat).fold(0.0, (s, e) => s + e.amount);

  void changeMonth(int d) =>
      setState(() => month = DateTime(month.year, month.month + d));

  Future<void> addExpense() async {
    final e = await showModalBottomSheet<Expense>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: AddSheet(month: month)),
    );
    if (e != null) {
      setState(() => expenses.add(e));
      save();
    }
  }

  Future<void> editBudget() async {
    final incCtl = TextEditingController(text: income > 0 ? income.round().toString() : '');
    final ctls = {
      for (final c in cats)
        c.id: TextEditingController(
            text: (limits[c.id] ?? 0) > 0 ? limits[c.id]!.round().toString() : '')
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) {
        var validationError = '';
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) => Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Text('الدخل والحدود الشهرية'),
              content: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                    controller: incCtl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setDialogState(() => validationError = ''),
                    decoration: const InputDecoration(
                      labelText: 'الدخل الشهري (ج.م)',
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                    ),
                  ),
                  for (final c in cats)
                    TextField(
                      controller: ctls[c.id],
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setDialogState(() => validationError = ''),
                      decoration: InputDecoration(labelText: 'حد ${c.name} (ج.م)'),
                    ),
                  const SizedBox(height: 12),
                  Builder(builder: (_) {
                    final totalLimits = ctls.values.fold<double>(
                      0,
                      (sum, ctl) => sum + (double.tryParse(ctl.text.trim()) ?? 0),
                    );
                    final monthlyIncome = double.tryParse(incCtl.text.trim()) ?? 0;
                    return Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'مجموع الحدود: ${money(totalLimits)} من ${money(monthlyIncome)}',
                        style: TextStyle(
                          color: totalLimits > monthlyIncome
                              ? Theme.of(dialogContext).colorScheme.error
                              : null,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }),
                  if (validationError.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        validationError,
                        style: TextStyle(color: Theme.of(dialogContext).colorScheme.error),
                      ),
                    ),
                  ],
                ]),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('إلغاء')),
                FilledButton(
                    onPressed: () {
                      final totalLimits = ctls.values.fold<double>(
                        0,
                        (sum, ctl) => sum + (double.tryParse(ctl.text.trim()) ?? 0),
                      );
                      final monthlyIncome = double.tryParse(incCtl.text.trim()) ?? 0;
                      if (totalLimits > monthlyIncome) {
                        setDialogState(() {
                          validationError = 'مجموع الحدود أكبر من الدخل الشهري';
                        });
                        return;
                      }
                      Navigator.pop(dialogContext, true);
                    },
                    child: const Text('حفظ')),
              ],
            ),
          ),
        );
      },
    );
    if (ok == true) {
      setState(() {
        income = double.tryParse(incCtl.text.trim()) ?? 0;
        for (final c in cats) {
          limits[c.id] = double.tryParse(ctls[c.id]!.text.trim()) ?? 0;
        }
      });
      save();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final total = cats.fold(0.0, (s, c) => s + spent(c.id));
    final left = income - total;
    final list = monthExpenses;
    return Scaffold(
      appBar: AppBar(
        title: const Text('ميزانية البيت'),
        actions: [
          IconButton(
              tooltip: 'الدخل والحدود',
              onPressed: editBudget,
              icon: const Icon(Icons.tune_rounded)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addExpense,
        icon: const Icon(Icons.add),
        label: const Text('مصروف جديد'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                onPressed: () => changeMonth(-1),
                icon: const Icon(Icons.chevron_right_rounded)),
            Text('${monthNames[month.month - 1]} ${month.year}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            IconButton(
                onPressed: () => changeMonth(1),
                icon: const Icon(Icons.chevron_left_rounded)),
          ]),
          Card(
            color: const Color(0xFF1E6F5C),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('المتبقي هذا الشهر',
                    style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 4),
                Text(income > 0 ? money(left) : '—',
                    style: TextStyle(
                        color: left < 0 ? const Color(0xFFFFB4A9) : Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                      child: Text('الدخل: ${income > 0 ? money(income) : 'لم يحدد'}',
                          style: const TextStyle(color: Colors.white))),
                  Expanded(
                      child: Text('المصروف: ${money(total)}',
                          style: const TextStyle(color: Colors.white))),
                ]),
                if (income <= 0)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('اضغط على أيقونة الإعدادات فوق لتحديد الدخل والحدود',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          for (final c in cats) CatCard(cat: c, spent: spent(c.id), limit: limits[c.id] ?? 0),
          const SizedBox(height: 12),
          const Text('آخر المصاريف',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('مفيش مصاريف في الشهر ده لسه')),
            ),
          for (final e in list)
            Dismissible(
              key: ValueKey(e.id),
              direction: DismissDirection.horizontal,
              background: Container(
                  color: Colors.red.shade300,
                  alignment: Alignment.center,
                  child: const Icon(Icons.delete, color: Colors.white)),
              onDismissed: (_) {
                setState(() => expenses.removeWhere((x) => x.id == e.id));
                save();
              },
              child: ListTile(
                leading: CircleAvatar(
                    backgroundColor: catOf(e.cat).color.withOpacity(0.15),
                    child: Icon(catOf(e.cat).icon, color: catOf(e.cat).color)),
                title: Text(e.sub),
                subtitle: Text(
                    '${e.date.day}/${e.date.month}${e.note.isEmpty ? '' : '  -  ${e.note}'}'),
                trailing: Text(money(e.amount),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          if (list.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Center(
                  child: Text('اسحب أي مصروف لحذفه',
                      style: TextStyle(color: Colors.grey, fontSize: 12))),
            ),
        ],
      ),
    );
  }
}

class CatCard extends StatelessWidget {
  final Cat cat;
  final double spent;
  final double limit;
  const CatCard({super.key, required this.cat, required this.spent, required this.limit});

  @override
  Widget build(BuildContext context) {
    final over = limit > 0 && spent > limit;
    final ratio = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
    return Card(
      elevation: 0,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(cat.icon, color: cat.color),
            const SizedBox(width: 8),
            Text(cat.name,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const Spacer(),
            Text(money(spent),
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: over ? Colors.red : Colors.black87)),
          ]),
          if (limit > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                color: over ? Colors.red : cat.color,
                backgroundColor: cat.color.withOpacity(0.12),
              ),
            ),
            const SizedBox(height: 6),
            Text(
                over
                    ? 'تعديت الحد بـ ${money(spent - limit)}'
                    : 'باقي ${money(limit - spent)} من ${money(limit)}',
                style: TextStyle(
                    fontSize: 12, color: over ? Colors.red : Colors.black54)),
          ],
        ]),
      ),
    );
  }
}

class AddSheet extends StatefulWidget {
  final DateTime month;
  const AddSheet({super.key, required this.month});
  @override
  State<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<AddSheet> {
  String cat = 'food';
  String? sub;
  final amountCtl = TextEditingController();
  final noteCtl = TextEditingController();
  late DateTime date;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    date = (n.year == widget.month.year && n.month == widget.month.month)
        ? n
        : DateTime(widget.month.year, widget.month.month, 1);
    sub = catOf(cat).subs.first;
  }

  @override
  Widget build(BuildContext context) {
    final c = catOf(cat);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('مصروف جديد',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            for (final k in cats)
              ChoiceChip(
                label: Text(k.name),
                selected: cat == k.id,
                onSelected: (_) => setState(() {
                  cat = k.id;
                  sub = k.subs.first;
                }),
              ),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: sub,
            decoration: const InputDecoration(labelText: 'النوع'),
            items: [
              for (final s in c.subs) DropdownMenuItem(value: s, child: Text(s))
            ],
            onChanged: (v) => setState(() => sub = v),
          ),
          TextField(
            controller: amountCtl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'المبلغ (ج.م)'),
          ),
          TextField(
            controller: noteCtl,
            decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)'),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Text('التاريخ: ${date.day}/${date.month}/${date.year}'),
            const Spacer(),
            TextButton(
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (d != null) setState(() => date = d);
              },
              child: const Text('تغيير'),
            ),
          ]),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                final a = double.tryParse(amountCtl.text.trim().replaceAll(',', '.'));
                if (a == null || a <= 0) return;
                Navigator.pop(
                    context,
                    Expense(DateTime.now().microsecondsSinceEpoch.toString(), cat,
                        sub ?? c.subs.first, a, noteCtl.text.trim(), date));
              },
              child: const Text('حفظ'),
            ),
          ),
        ]),
      ),
    );
  }
}
