import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/map_marker.dart';
import '../../../components/basic/booth_category_icon.dart';

/// 클러스터를 눌렀을 때 그 자리의 부스를 보여 주는 바텀시트.
///
/// 부스를 누르면 그 부스를 돌려주며 닫힙니다 (`Navigator.pop(booth)`).
/// 시안이 없는 임시 화면이라 바텀시트 카드(APP-47)가 나오면 바꿉니다.
class MapClusterSheet extends StatelessWidget {
  const MapClusterSheet({super.key, required this.booths});

  final List<MapMarker> booths;

  static Future<MapMarker?> show(
    BuildContext context,
    List<MapMarker> booths,
  ) => showModalBottomSheet<MapMarker>(
    context: context,
    // 지도 탭은 하단 탭 바 안쪽 내비게이터라, 루트에 띄워야 탭 바 위로 올라옵니다.
    useRootNavigator: true,
    backgroundColor: AppColors.canvas,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => MapClusterSheet(booths: booths),
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                0,
                AppSpacing.screenHorizontal,
                AppSpacing.s8,
              ),
              child: Text(
                '이 자리의 부스 ${booths.length}곳',
                style: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.foreground,
                ),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final booth in booths)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenHorizontal,
                      ),
                      leading: Icon(
                        BoothCategoryIcon.of(booth.category),
                        color: AppColors.foreground,
                      ),
                      title: Text(
                        booth.name,
                        style: AppTypography.body.copyWith(
                          color: AppColors.foreground,
                        ),
                      ),
                      onTap: () => Navigator.of(context).pop(booth),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
