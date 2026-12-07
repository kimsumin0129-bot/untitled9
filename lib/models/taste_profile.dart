// ============================================================
// 입맛 반영 (AI에게 보내는 요청 맨 끝에 붙는 나만의 메모)
// ============================================================

class TasteProfile {
  final String note; // 사용자가 자유롭게 적은 입맛 메모

  TasteProfile([this.note = '']);

  bool get isEmpty => note.trim().isEmpty;

  /// 카드에 보여줄 한 줄 요약 (줄바꿈 제거)
  String get oneLine => note.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// AI 프롬프트 맨 끝에 붙는 참고사항
  String toPrompt() {
    if (isEmpty) return '';
    return '\n\n[사용자 입맛 반영 — 레시피를 만들 때 반드시 지키세요]\n'
        '${note.trim()}\n'
        '위 내용에 맞게 ingredients·seasonings의 amount와 레시피 details의 양을 조절하고, '
        '싫어하는 재료가 있으면 빼거나 다른 재료로 대체하세요.';
  }
}
