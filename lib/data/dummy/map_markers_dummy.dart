import 'dart:ui';

import '../models/booth_category.dart';
import '../models/map_marker.dart';

// spaceId 는 assets/maps/campus.json 의 2층 공간입니다. 실제 부스 위치는 서버(SRV-24) 연동 시 받습니다.
const List<MapMarker> mapMarkersDummy = [
  BoothMapMarker(
    id: 'booth-3-1',
    position: Offset(0.72, 0.30),
    spaceId: 'plan-2f-class6',
    name: '3-1 로제떡볶이',
    category: BoothCategory.snack,
  ),
  BoothMapMarker(
    id: 'booth-2-3',
    position: Offset(0.42, 0.47),
    spaceId: 'plan-2f-class2',
    name: '2-3 타코야끼',
    category: BoothCategory.dessert,
  ),
  BoothMapMarker(
    id: 'booth-1-2',
    position: Offset(0.28, 0.68),
    spaceId: 'plan-2f-library1',
    name: '1-2 보드게임',
    category: BoothCategory.activity,
  ),
  ClusterMapMarker(
    id: 'cluster-a',
    position: Offset(0.72, 0.56),
    spaceId: 'plan-2f-class3',
    count: 5,
  ),
  ClusterMapMarker(
    id: 'cluster-b',
    position: Offset(0.20, 0.32),
    spaceId: 'plan-2f-teachers',
    count: 12,
  ),
];
