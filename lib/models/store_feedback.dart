import '../utils/format.dart';

/// 배달집 피드백 한 건 (나만의 한 줄 평)
class StoreFeedback {
  final String id;
  final String storeName;
  final String menu;
  final String date;
  final String recordId; // 어떤 배달 기록에 대한 피드백인지 (없으면 '')
  final int rating; // 1~5
  final bool reorder; // 다시 시킬지
  final List<String> tags;
  final String memo;

  StoreFeedback({
    String? id,
    required this.storeName,
    required this.menu,
    required this.date,
    this.recordId = '',
    required this.rating,
    required this.reorder,
    this.tags = const [],
    this.memo = '',
  }) : id = id ?? newId();

  Map<String, dynamic> toJson() => {
    'id': id,
    'storeName': storeName,
    'menu': menu,
    'date': date,
    'recordId': recordId,
    'rating': rating,
    'reorder': reorder,
    'tags': tags,
    'memo': memo,
  };

  factory StoreFeedback.fromJson(Map<String, dynamic> j) => StoreFeedback(
    id: j['id']?.toString(),
    storeName: (j['storeName'] ?? '').toString(),
    menu: (j['menu'] ?? '').toString(),
    date: (j['date'] ?? '').toString(),
    recordId: (j['recordId'] ?? '').toString(),
    rating: toInt(j['rating']).clamp(1, 5).toInt(),
    reorder: j['reorder'] == true,
    tags: j['tags'] is List
        ? (j['tags'] as List).map((e) => e.toString()).toList()
        : <String>[],
    memo: (j['memo'] ?? '').toString(),
  );
}

const List<String> kFeedbackTags = [
  '😋 맛있음',
  '😐 그저 그럼',
  '🍚 양 많음',
  '🥄 양 적음',
  '💸 가성비 좋음',
  '💰 비쌈',
  '🚀 빨리 옴',
  '🐢 배달 느림',
  '📦 포장 깔끔',
  '🧊 식어서 옴',
];
