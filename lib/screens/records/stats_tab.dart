import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/meal_record.dart';
import '../../models/taste_profile.dart';
import '../../services/record_store.dart';
import '../../services/taste_store.dart';
import '../../state/app_state.dart';
import '../../utils/format.dart';
import '../delivery/delivery_analysis_page.dart';
import 'taste_page.dart';

// ============================================================
// 탭 3. 기록 — 목적: "월별 지출·절약 확인"
// ============================================================

class StatsTab extends StatefulWidget {
  const StatsTab({super.key});

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> with DataReload<StatsTab> {
  List<MealRecord> _records = [];
  TasteProfile _taste = TasteProfile();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String? _selectedDay = dateKey(DateTime.now());

  @override
  Future<void> reload() async {
    final r = await RecordStore.load();
    final t = await TasteStore.load();
    if (!mounted) return;
    setState(() {
      _records = r;
      _taste = t;
    });
  }

  String get _monthPrefix =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  List<MealRecord> get _monthRecords =>
      _records.where((r) => r.date.startsWith(_monthPrefix)).toList();

  void _moveMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _selectedDay = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final monthRecs = _monthRecords;
    final deliveries = monthRecs.where((r) => r.type == 'delivery').toList();
    final cooks = monthRecs.where((r) => r.type == 'cook').toList();
    final deliverySum = deliveries.fold<int>(0, (s, r) => s + r.amount);
    final cookSum = cooks.fold<int>(0, (s, r) => s + r.amount);
    final savedSum = cooks.fold<int>(0, (s, r) => s + r.saved);

    final dayRecs = _selectedDay == null
        ? <MealRecord>[]
        : _records.where((r) => r.date == _selectedDay).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('📅 식비 기록')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                  onPressed: () => _moveMonth(-1),
                  icon: const Icon(Icons.chevron_left)),
              Text('${_month.year}년 ${_month.month}월',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(
                  onPressed: () => _moveMonth(1),
                  icon: const Icon(Icons.chevron_right)),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _statCard('🛵 배달 지출 분석', won(deliverySum),
                    '${deliveries.length}회 · 눌러서 분석 >', kButter, kInk,
                    onTap: () => openDeliveryAnalysis(context)),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _statCard(
                    '🍳 해먹기 지출',
                    won(cookSum),
                    _taste.isEmpty
                        ? '${cooks.length}회 · 🧂 입맛 입력 >'
                        : '${cooks.length}회 · 🧂 입맛 수정 >',
                    kMint,
                    kInk,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TastePage()),
                    )),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _statCard('💰 해 먹어서 아낀 금액', won(savedSum), '배달비 포함 기준',
              kButter, kInk),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _buildCalendar(),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            children: [
              _legend(kButterDeep, '배달'),
              _legend(kMintDeep, '해먹기'),
              _legend(kSkyDeep, '둘 다'),
            ],
          ),
          const SizedBox(height: 16),
          if (_selectedDay != null) ...[
            Text('$_selectedDay 기록',
                style:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            if (dayRecs.isEmpty)
              const Text('기록 없음', style: TextStyle(color: Colors.black45)),
            ...dayRecs.map((r) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Text(r.type == 'delivery' ? '🛵' : '🍳',
                  style: const TextStyle(fontSize: 22)),
              title: Text(r.menu),
              subtitle: Text(r.type == 'delivery'
                  ? '${r.store.isEmpty ? '배달' : r.store} · 배달비 포함'
                  : '해먹기 · ${won(r.saved)} 절약'),
              trailing: Text(won(r.amount),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            )),
          ],
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = first.weekday % 7; // 일요일 시작
    final todayKey = dateKey(DateTime.now());

    final Map<String, Set<String>> typesByDay = {};
    for (final r in _monthRecords) {
      typesByDay.putIfAbsent(r.date, () => <String>{}).add(r.type);
    }

    final cells = <Widget>[];
    const weekdays = ['일', '월', '화', '수', '목', '금', '토'];
    for (int i = 0; i < 7; i++) {
      cells.add(Center(
        child: Text(weekdays[i],
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: i == 0
                    ? Colors.red
                    : (i == 6 ? Colors.blue : Colors.black54))),
      ));
    }
    for (int i = 0; i < offset; i++) {
      cells.add(const SizedBox());
    }
    for (int d = 1; d <= daysInMonth; d++) {
      final key = dateKey(DateTime(_month.year, _month.month, d));
      final types = typesByDay[key] ?? <String>{};
      Color? bg;
      if (types.contains('delivery') && types.contains('cook')) {
        bg = kSkyDeep;
      } else if (types.contains('delivery')) {
        bg = kButterDeep;
      } else if (types.contains('cook')) {
        bg = kMintDeep;
      }
      final selected = key == _selectedDay;

      cells.add(GestureDetector(
        onTap: () => setState(() => _selectedDay = key),
        child: Container(
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: selected
                ? Border.all(color: Colors.black87, width: 2)
                : (key == todayKey
                ? Border.all(color: Colors.orange, width: 2)
                : null),
          ),
          alignment: Alignment.center,
          child: Text('$d',
              style: TextStyle(
                  color: kInk,
                  fontWeight:
                  bg != null ? FontWeight.bold : FontWeight.normal)),
        ),
      ));
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: cells,
    );
  }

  Widget _statCard(
      String title, String value, String sub, Color bg, Color fg,
      {VoidCallback? onTap}) {
    return Card(
      color: bg,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Text(title, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 4),
              Text(value,
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold, color: fg)),
              Text(sub,
                  style: const TextStyle(fontSize: 12, color: Colors.black45)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legend(Color c, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
