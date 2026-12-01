import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const BudgetApp());

const iconList = <IconData>[
  Icons.home_rounded,
  Icons.shopping_basket_rounded,
  Icons.directions_bus_rounded,
  Icons.checkroom_rounded,
  Icons.fitness_center_rounded,
  Icons.card_giftcard_rounded,
  Icons.diamond_rounded,
  Icons.beach_access_rounded,
  Icons.school_rounded,
  Icons.category_rounded,
  Icons.pets_rounded,
  Icons.child_care_rounded,
  Icons.local_hospital_rounded,
  Icons.savings_rounded,
];

const palette = <int>[
  0xFF1E6F5C, 0xFF16A085, 0xFF2F6DB5, 0xFF795548,
  0xFFE91E63, 0xFFC0392B, 0xFF8E44AD, 0xFFE67E22,
  0xFF3F51B5, 0xFF607D8B, 0xFFF4B400, 0xFF009688,
];

const monthNames = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];

const brand = Color(0xFF1E6F5C);

class Cat {
  String id;
  String name;
  int icon;
  int color;
  List<String> subs;
  bool essential;
  Cat(this.id, this.name, this.icon, this.color, this.subs, this.essential);

  Color get col => Color(color);
  IconData get ic => iconList[icon % iconList.length];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'color': color,
        'subs': subs,
        'essential': essential,
      };

  factory Cat.fromJson(Map<String, dynamic> j) => Cat(
        j['id'] as String,
        j['name'] as String,
        j['icon'] as int,
        j['color'] as int,
        (j['subs'] as List).map((e) => e.toString()).toList(),
        j['essential'] as bool,
      );
}

List<Cat> defaultCats() => [
      Cat('fixed', 'ثابتة', 0, 0xFF1E6F5C,
          ['إيجار', 'كهرباء', 'مياه', 'غاز', 'إنترنت', 'موبايل', 'أقساط', 'اشتراكات'], true),
      Cat('food', 'أكل وبيت', 1, 0xFF16A085,
          ['سوبرماركت', 'خضار وفاكهة', 'لحوم وفراخ', 'منظفات', 'أدوات منزلية'], true),
      Cat('transport', 'مواصلات', 2, 0xFF2F6DB5,
          ['بنزين', 'مترو وميني باص', 'أوبر', 'صيانة عربية'], true),
      Cat('clothes', 'ملابس وشوزات', 3, 0xFF795548,
          ['هدوم', 'شوزات', 'شنط', 'إكسسوارات'], false),
      Cat('health', 'صحة ورياضة', 4, 0xFFE91E63,
          ['جيم', 'دكتور', 'أدوية', 'مكملات'], true),
      Cat('social', 'اجتماعيات ومجاملات', 5, 0xFFC0392B,
          ['فرح', 'عزاء', 'هدية', 'عيدية', 'نقوط', 'عزومة'], true),
      Cat('luxury', 'رفاهيات', 6, 0xFF8E44AD,
          ['إلكترونيات', 'كوافير', 'اشتراكات ترفيه', 'تسوق'], false),
      Cat('outing', 'فسح', 7, 0xFFE67E22,
          ['مطاعم', 'كافيهات', 'سينما', 'سفر ورحلات'], false),
      Cat('edu', 'تعليم وتطوير', 8, 0xFF3F51B5,
          ['كورسات', 'كتب', 'مصاريف مدارس'], true),
    ];

class Expense {
  final String id;
  final String cat;
  final String sub;
  final double amount;
  final String note;
  final DateTime date;
  final bool essential;
  Expense(this.id, this.cat, this.sub, this.amount, this.note, this.date, this.essential);

  Map<String, dynamic> toJson() => {
        'id': id,
        'cat': cat,
        'sub': sub,
        'amount': amount,
        'note': note,
        'date': date.toIso8601String(),
        'essential': essential,
      };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        j['id'] as String,
        j['cat'] as String,
        j['sub'] as String,
        (j['amount'] as num).toDouble(),
        j['note'] as String,
        DateTime.parse(j['date'] as String),
        (j['essential'] as bool?) ?? true,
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

class Store extends ChangeNotifier {
  List<Cat> cats = defaultCats();
  List<Expense> expenses = [];
  double income = 0;
  Map<String, double> limits = {};
  late DateTime month;
  bool loaded = false;

  Store() {
    final n = DateTime.now();
    month = DateTime(n.year, n.month);
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final cr = p.getString('cats');
    if (cr != null) {
      cats = (jsonDecode(cr) as List)
          .map((e) => Cat.fromJson(e as Map<String, dynamic>))
          .toList();
    }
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
    }
    const legacy = {'variable': 'food'};
    expenses = [
      for (final e in expenses)
        legacy.containsKey(e.cat)
            ? Expense(e.id, legacy[e.cat]!, e.sub, e.amount, e.note, e.date, true)
            : e
    ];
    for (final k in legacy.keys) {
      if (limits.containsKey(k)) {
        limits[legacy[k]!] = (limits[legacy[k]!] ?? 0) + limits[k]!;
        limits.remove(k);
      }
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('cats', jsonEncode(cats.map((e) => e.toJson()).toList()));
    await p.setString('expenses', jsonEncode(expenses.map((e) => e.toJson()).toList()));
    await p.setDouble('income', income);
    await p.setString('limits', jsonEncode(limits));
  }

  void changed() {
    notifyListeners();
    save();
  }

  Cat catOf(String id) {
    for (final c in cats) {
      if (c.id == id) return c;
    }
    return Cat('?', 'غير مصنف', 9, 0xFF888888, [], true);
  }

  void changeMonth(int d) {
    month = DateTime(month.year, month.month + d);
    notifyListeners();
  }

  List<Expense> expensesOf(DateTime m) {
    final list = expenses
        .where((e) => e.date.year == m.year && e.date.month == m.month)
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  double totalOf(DateTime m) =>
      expensesOf(m).fold(0.0, (s, e) => s + e.amount);

  double spentCat(DateTime m, String id) => expensesOf(m)
      .where((e) => e.cat == id)
      .fold(0.0, (s, e) => s + e.amount);
}

class BudgetApp extends StatelessWidget {
  const BudgetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ميزانية البيت',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: brand,
        scaffoldBackgroundColor: const Color(0xFFF6F7F5),
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final store = Store();
  int tab = 0;

  @override
  void initState() {
    super.initState();
    store.load();
  }

  Future<void> addExpense() async {
    final e = await showModalBottomSheet<Expense>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Directionality(
          textDirection: TextDirection.rtl, child: AddSheet(store: store)),
    );
    if (e != null) {
      store.expenses.add(e);
      store.changed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        if (!store.loaded) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final titles = ['ميزانية البيت', 'التحليل', 'الإعدادات'];
        final pages = <Widget>[
          HomePage(store: store),
          AnalysisPage(store: store),
          SettingsPage(store: store),
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text(titles[tab]),
          ),
          floatingActionButton: tab == 2
              ? null
              : FloatingActionButton.extended(
                  onPressed: addExpense,
                  icon: const Icon(Icons.add),
                  label: const Text('مصروف جديد'),
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
              NavigationDestination(icon: Icon(Icons.pie_chart_rounded), label: 'التحليل'),
              NavigationDestination(icon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
            ],
          ),
          body: Column(children: [
            if (tab != 2) MonthBar(store: store),
            Expanded(child: pages[tab]),
          ]),
        );
      },
    );
  }
}

class MonthBar extends StatelessWidget {
  final Store store;
  const MonthBar({super.key, required this.store});
  @override
  Widget build(BuildContext context) {
    final m = store.month;
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      IconButton(
          onPressed: () => store.changeMonth(-1),
          icon: const Icon(Icons.chevron_right_rounded)),
      Text('${monthNames[m.month - 1]} ${m.year}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      IconButton(
          onPressed: () => store.changeMonth(1),
          icon: const Icon(Icons.chevron_left_rounded)),
    ]);
  }
}

class HomePage extends StatelessWidget {
  final Store store;
  const HomePage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final m = store.month;
    final total = store.totalOf(m);
    final left = store.income - total;
    final list = store.expensesOf(m);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        Card(
          color: brand,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('المتبقي هذا الشهر', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 4),
              Text(store.income > 0 ? money(left) : '—',
                  style: TextStyle(
                      color: left < 0 ? const Color(0xFFFFB4A9) : Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: Text(
                        'الدخل: ${store.income > 0 ? money(store.income) : 'لم يحدد'}',
                        style: const TextStyle(color: Colors.white))),
                Expanded(
                    child: Text('المصروف: ${money(total)}',
                        style: const TextStyle(color: Colors.white))),
              ]),
              if (store.income <= 0)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('حدد دخلك وحدود الفئات من تبويب الإعدادات',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                ),
            ]),
          ),
        ),
        for (final c in store.cats)
          CatCard(
              cat: c,
              spent: store.spentCat(m, c.id),
              limit: store.limits[c.id] ?? 0),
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
              store.expenses.removeWhere((x) => x.id == e.id);
              store.changed();
            },
            child: ListTile(
              leading: CircleAvatar(
                  backgroundColor: store.catOf(e.cat).col.withOpacity(0.15),
                  child: Icon(store.catOf(e.cat).ic, color: store.catOf(e.cat).col)),
              title: Text(e.sub),
              subtitle: Text(
                  '${store.catOf(e.cat).name} · ${e.essential ? 'أساسي' : 'كماليات'} · ${e.date.day}/${e.date.month}${e.note.isEmpty ? '' : ' · ${e.note}'}'),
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
            Icon(cat.ic, color: cat.col),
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
                color: over ? Colors.red : cat.col,
                backgroundColor: cat.col.withOpacity(0.12),
              ),
            ),
            const SizedBox(height: 6),
            Text(
                over
                    ? 'تعديت الحد بـ ${money(spent - limit)}'
                    : 'باقي ${money(limit - spent)} من ${money(limit)}',
                style: TextStyle(fontSize: 12, color: over ? Colors.red : Colors.black54)),
          ],
        ]),
      ),
    );
  }
}

class DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  DonutPainter(this.values, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    final rect = Rect.fromLTWH(14, 14, size.width - 28, size.height - 28);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26;
    if (total <= 0) {
      p.color = Colors.black12;
      canvas.drawArc(rect, 0, math.pi * 2, false, p);
      return;
    }
    double start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      p.color = colors[i];
      canvas.drawArc(rect, start, sweep, false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant DonutPainter oldDelegate) => true;
}

class AnalysisPage extends StatelessWidget {
  final Store store;
  const AnalysisPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final m = store.month;
    final now = DateTime.now();
    final list = store.expensesOf(m);
    final total = store.totalOf(m);
    final prevTotal = store.totalOf(DateTime(m.year, m.month - 1));
    final daysInMonth = DateTime(m.year, m.month + 1, 0).day;
    final isCurrent = now.year == m.year && now.month == m.month;
    final days = isCurrent ? now.day : daysInMonth;
    final avg = total / days;

    final rows = <MapEntry<Cat, double>>[];
    for (final c in store.cats) {
      final v = store.spentCat(m, c.id);
      if (v > 0) rows.add(MapEntry(c, v));
    }
    rows.sort((a, b) => b.value.compareTo(a.value));

    final essentialSum =
        list.where((e) => e.essential).fold(0.0, (s, e) => s + e.amount);
    final luxurySum = total - essentialSum;

    final subs = <String, double>{};
    for (final e in list) {
      subs[e.sub] = (subs[e.sub] ?? 0) + e.amount;
    }
    final top = subs.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final alerts = <String>[];
    for (final c in store.cats) {
      final lim = store.limits[c.id] ?? 0;
      if (lim > 0) {
        final s = store.spentCat(m, c.id);
        if (s >= lim) {
          alerts.add('${c.name}: تعديت الحد');
        } else if (s >= lim * 0.9) {
          alerts.add('${c.name}: وصلت ${(s / lim * 100).round()}% من الحد');
        }
      }
    }

    final months = <DateTime>[
      for (var i = 5; i >= 0; i--) DateTime(m.year, m.month - i)
    ];
    final mv = months.map((d) => store.totalOf(d)).toList();
    final maxV = mv.fold(0.0, (a, b) => math.max(a, b));

    String cmp;
    if (prevTotal <= 0) {
      cmp = 'مفيش بيانات للشهر اللي فات للمقارنة';
    } else {
      final pct = ((total - prevTotal) / prevTotal * 100).round();
      cmp = pct >= 0
          ? 'أعلى بـ $pct% من الشهر اللي فات'
          : 'أقل بـ ${-pct}% من الشهر اللي فات';
    }

    Widget card(String title, Widget child) => Card(
          elevation: 0,
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              child,
            ]),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        if (alerts.isNotEmpty)
          Card(
            color: const Color(0xFFFDECEA),
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('تنبيهات',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                for (final a in alerts) Text(a, style: const TextStyle(color: Colors.red)),
              ]),
            ),
          ),
        card(
          'ملخص الشهر',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(money(total),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('متوسط الصرف في اليوم: ${money(avg)}'),
            Text(cmp, style: const TextStyle(color: Colors.black54)),
            Text('عدد العمليات: ${list.length}',
                style: const TextStyle(color: Colors.black54)),
          ]),
        ),
        card(
          'توزيع المصاريف على الفئات',
          rows.isEmpty
              ? const Text('مفيش مصاريف في الشهر ده')
              : Row(children: [
                  SizedBox(
                    width: 150,
                    height: 150,
                    child: CustomPaint(
                        painter: DonutPainter(rows.map((r) => r.value).toList(),
                            rows.map((r) => r.key.col).toList())),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (final r in rows)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(children: [
                            Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                    color: r.key.col, shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Expanded(
                                child: Text(r.key.name,
                                    style: const TextStyle(fontSize: 12))),
                            Text('${(r.value / total * 100).round()}%',
                                style: const TextStyle(fontSize: 12)),
                          ]),
                        ),
                    ]),
                  ),
                ]),
        ),
        card(
          'أساسي مقابل كماليات',
          total <= 0
              ? const Text('مفيش مصاريف في الشهر ده')
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      height: 16,
                      child: Row(children: [
                        Expanded(
                            flex: math.max(1, (essentialSum * 1000).round()),
                            child: Container(color: const Color(0xFF1E6F5C))),
                        Expanded(
                            flex: math.max(1, (luxurySum * 1000).round()),
                            child: Container(color: const Color(0xFFF4B400))),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                      'أساسي: ${money(essentialSum)} (${(essentialSum / total * 100).round()}%)'),
                  Text(
                      'كماليات: ${money(luxurySum)} (${(luxurySum / total * 100).round()}%)'),
                ]),
        ),
        card(
          'آخر 6 شهور',
          SizedBox(
            height: 130,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < months.length; i++)
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text(mv[i] > 0 ? '${(mv[i] / 1000).toStringAsFixed(1)}k' : '',
                        style: const TextStyle(fontSize: 10)),
                    const SizedBox(height: 2),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      height: maxV > 0 ? math.max(3.0, 80 * mv[i] / maxV) : 3.0,
                      decoration: BoxDecoration(
                          color: i == months.length - 1
                              ? brand
                              : brand.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(4)),
                    ),
                    const SizedBox(height: 4),
                    Text(monthNames[months[i].month - 1],
                        style: const TextStyle(fontSize: 10)),
                  ]),
                ),
            ]),
          ),
        ),
        card(
          'أكتر 3 بنود صرف',
          top.isEmpty
              ? const Text('مفيش مصاريف في الشهر ده')
              : Column(children: [
                  for (final t in top.take(3))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [
                        Expanded(child: Text(t.key)),
                        Text(money(t.value),
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ]),
                    ),
                ]),
        ),
      ],
    );
  }
}

class SettingsPage extends StatefulWidget {
  final Store store;
  const SettingsPage({super.key, required this.store});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController incCtl;

  @override
  void initState() {
    super.initState();
    final i = widget.store.income;
    incCtl = TextEditingController(text: i > 0 ? i.round().toString() : '');
  }

  Future<void> editCat(Cat? existing) async {
    final store = widget.store;
    final nameCtl = TextEditingController(text: existing?.name ?? '');
    final limCtl = TextEditingController(
        text: existing != null && (store.limits[existing.id] ?? 0) > 0
            ? store.limits[existing.id]!.round().toString()
            : '');
    final subsCtl =
        TextEditingController(text: existing == null ? '' : existing.subs.join('\n'));
    var essential = existing?.essential ?? true;
    var color = existing?.color ?? palette[0];
    var icon = existing?.icon ?? 9;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, setS) => AlertDialog(
            title: Text(existing == null ? 'فئة جديدة' : 'تعديل الفئة'),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: nameCtl,
                    decoration: const InputDecoration(labelText: 'اسم الفئة')),
                TextField(
                    controller: limCtl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'الحد الشهري (ج.م)')),
                TextField(
                    controller: subsCtl,
                    maxLines: 5,
                    minLines: 3,
                    decoration: const InputDecoration(
                        labelText: 'البنود (كل بند في سطر)',
                        alignLabelWithHint: true)),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('أساسي (غير كماليات)'),
                    value: essential,
                    onChanged: (v) => setS(() => essential = v)),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final c in palette)
                    GestureDetector(
                      onTap: () => setS(() => color = c),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                            color: Color(c),
                            shape: BoxShape.circle,
                            border: Border.all(
                                width: 3,
                                color: color == c ? Colors.black : Colors.transparent)),
                      ),
                    ),
                ]),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (var i = 0; i < iconList.length; i++)
                    GestureDetector(
                      onTap: () => setS(() => icon = i),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                            color: icon == i
                                ? Color(color).withOpacity(0.2)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8)),
                        child: Icon(iconList[i], color: Color(color)),
                      ),
                    ),
                ]),
              ]),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('إلغاء')),
              FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('حفظ')),
            ],
          ),
        ),
      ),
    );
    if (ok == true && nameCtl.text.trim().isNotEmpty) {
      final subs = subsCtl.text
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final lim = double.tryParse(limCtl.text.trim()) ?? 0;
      if (existing == null) {
        final c = Cat('c${DateTime.now().microsecondsSinceEpoch}', nameCtl.text.trim(),
            icon, color, subs, essential);
        store.cats.add(c);
        store.limits[c.id] = lim;
      } else {
        existing.name = nameCtl.text.trim();
        existing.icon = icon;
        existing.color = color;
        existing.subs = subs;
        existing.essential = essential;
        store.limits[existing.id] = lim;
      }
      store.changed();
    }
  }

  Future<void> deleteCat(Cat c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('حذف ${c.name}؟'),
          content: const Text('المصاريف القديمة المسجلة فيها هتفضل موجودة تحت "غير مصنف".'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('حذف')),
          ],
        ),
      ),
    );
    if (ok == true) {
      widget.store.cats.removeWhere((x) => x.id == c.id);
      widget.store.limits.remove(c.id);
      widget.store.changed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Card(
          elevation: 0,
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('الدخل الشهري',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              TextField(
                controller: incCtl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'الدخل (ج.م)'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () {
                  store.income = double.tryParse(incCtl.text.trim()) ?? 0;
                  store.changed();
                  FocusScope.of(context).unfocus();
                },
                child: const Text('حفظ الدخل'),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          const Text('الفئات والحدود',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const Spacer(),
          TextButton.icon(
              onPressed: () => editCat(null),
              icon: const Icon(Icons.add),
              label: const Text('فئة جديدة')),
        ]),
        for (final c in store.cats)
          Card(
            elevation: 0,
            color: Colors.white,
            child: ListTile(
              leading: CircleAvatar(
                  backgroundColor: c.col.withOpacity(0.15),
                  child: Icon(c.ic, color: c.col)),
              title: Text(c.name),
              subtitle: Text(
                  '${(store.limits[c.id] ?? 0) > 0 ? 'الحد: ${money(store.limits[c.id]!)}' : 'بدون حد'} · ${c.essential ? 'أساسي' : 'كماليات'}\n${c.subs.join('، ')}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis),
              isThreeLine: true,
              onTap: () => editCat(c),
              trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => deleteCat(c)),
            ),
          ),
        const SizedBox(height: 8),
        const Center(
            child: Text('بياناتك محفوظة على موبايلك بس',
                style: TextStyle(color: Colors.grey, fontSize: 12))),
      ],
    );
  }
}

class AddSheet extends StatefulWidget {
  final Store store;
  const AddSheet({super.key, required this.store});
  @override
  State<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<AddSheet> {
  late String catId;
  String? sub;
  bool essential = true;
  final amountCtl = TextEditingController();
  final noteCtl = TextEditingController();
  late DateTime date;

  @override
  void initState() {
    super.initState();
    final s = widget.store;
    final n = DateTime.now();
    date = (n.year == s.month.year && n.month == s.month.month)
        ? n
        : DateTime(s.month.year, s.month.month, 1);
    final c = s.cats.isNotEmpty ? s.cats.first : s.catOf('?');
    catId = c.id;
    essential = c.essential;
    sub = c.subs.isNotEmpty ? c.subs.first : null;
  }

  Future<void> addSub() async {
    final ctl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('بند جديد'),
          content: TextField(
              controller: ctl, decoration: const InputDecoration(labelText: 'اسم البند')),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('إضافة')),
          ],
        ),
      ),
    );
    final name = ctl.text.trim();
    if (ok == true && name.isNotEmpty) {
      final c = widget.store.catOf(catId);
      if (!c.subs.contains(name)) c.subs.add(name);
      widget.store.changed();
      setState(() => sub = name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final c = store.catOf(catId);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('مصروف جديد',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const Text('الفئة', style: TextStyle(color: Colors.black54)),
              Wrap(spacing: 8, children: [
                for (final k in store.cats)
                  ChoiceChip(
                    avatar: Icon(k.ic, size: 18, color: k.col),
                    label: Text(k.name),
                    selected: catId == k.id,
                    onSelected: (_) => setState(() {
                      catId = k.id;
                      essential = k.essential;
                      sub = k.subs.isNotEmpty ? k.subs.first : null;
                    }),
                  ),
              ]),
              const SizedBox(height: 10),
              const Text('البند', style: TextStyle(color: Colors.black54)),
              Wrap(spacing: 8, children: [
                for (final s in c.subs)
                  ChoiceChip(
                    label: Text(s),
                    selected: sub == s,
                    onSelected: (_) => setState(() => sub = s),
                  ),
                ActionChip(
                    avatar: const Icon(Icons.add, size: 18),
                    label: const Text('بند جديد'),
                    onPressed: addSub),
              ]),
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
                ChoiceChip(
                    label: const Text('أساسي'),
                    selected: essential,
                    onSelected: (_) => setState(() => essential = true)),
                const SizedBox(width: 8),
                ChoiceChip(
                    label: const Text('كماليات'),
                    selected: !essential,
                    onSelected: (_) => setState(() => essential = false)),
              ]),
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
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final a = double.tryParse(amountCtl.text.trim().replaceAll(',', '.'));
                    if (a == null || a <= 0) return;
                    Navigator.pop(
                        context,
                        Expense(
                            DateTime.now().microsecondsSinceEpoch.toString(),
                            catId,
                            sub ?? 'أخرى',
                            a,
                            noteCtl.text.trim(),
                            date,
                            essential));
                  },
                  child: const Text('حفظ'),
                ),
              ),
            ]),
      ),
    );
  }
}
