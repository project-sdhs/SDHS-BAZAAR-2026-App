import '../../../data/models/booth_detail.dart';
import '../../../data/models/qr_pay.dart';

const BoothDetail sampleBooth = BoothDetail(
  id: 'sample',
  name: '2-3 타코야끼',
  className: '2학년 3반',
  isOpen: true,
  location: '신관 2층 복도',
  openHours: '10:00–15:00',
  intro: BoothIntro(
    title: '즉석에서 굽는 타코야끼',
    body: '2학년 3반이 직접 준비했습니다. 소스는 가쓰오 · 마요 · 매콤 세 가지 중에 고를 수 있어요.',
    notes: ['점심시간(12:00–13:00)은 대기가 길 수 있어요', '포장 용기는 개당 200크레딧이 추가됩니다'],
  ),
  menus: [
    PayMenu(
      id: 1,
      name: '타코야끼 8알',
      description: '소스 3종 중 선택',
      price: 3000,
      onSale: true,
      sortOrder: 1,
    ),
    PayMenu(
      id: 2,
      name: '타코야끼 4알',
      description: '맛보기',
      price: 1800,
      onSale: true,
      sortOrder: 2,
    ),
    PayMenu(
      id: 3,
      name: '치즈 타코야끼 6알',
      description: '모짜렐라 추가',
      price: 3500,
      onSale: true,
      sortOrder: 3,
    ),
    PayMenu(id: 4, name: '라무네', price: 2000, onSale: false, sortOrder: 4),
    PayMenu(
      id: 5,
      name: '사이다',
      description: '캔 250ml',
      price: 1500,
      onSale: true,
      sortOrder: 5,
    ),
    PayMenu(
      id: 6,
      name: '포장 용기',
      description: '1개당',
      price: 200,
      onSale: true,
      sortOrder: 6,
    ),
  ],
  operators: [
    BoothOperator(name: '김서연', role: '반장'),
    BoothOperator(name: '이도윤', role: '캐셔'),
  ],
);
