# components

여러 화면에서 다시 쓰는 디자인 시스템 위젯을 둡니다.
- `buttons/` — `AppButton`, `BottomCTA` (`buttons.dart` 하나만 import 하면 됩니다)
- `inputs/` — 텍스트 필드, 검색 필드 (`inputs.dart`)
- `feedback/` — 빈 상태, 토스트, 다이얼로그, 바텀시트 (`feedback.dart`)
- `booth_view/` — `BoothView` 부스 카드 3종 크기 (`booth_views.dart`)
- `credit_amount/` — `AppCreditAmount`, 문장 속 금액을 코인으로 바꾸는 `AppCreditText` (`credit_amounts.dart`에서 가져옵니다)
- `markdown/` — 부스 소개처럼 짧은 글을 그리는 `AppMarkdown` (제목 · 문단 · 목록 · 굵게, 금액은 코인으로 표시)
