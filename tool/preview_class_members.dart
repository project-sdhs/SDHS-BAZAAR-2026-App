// 반 인원 화면 미리보기 (서버 · 로그인 없이 예시 데이터로 봄. 앱 빌드에는 들어가지 않음).
//
// flutter run -t tool/preview_class_members.dart
import 'dart:convert';

import 'package:bazaar_app/app_providers.dart';
import 'package:bazaar_app/core/router/routes.dart';
import 'package:bazaar_app/core/theme/app_theme.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/repositories/class_repository.dart';
import 'package:bazaar_app/ui/pages/my/class/class_members_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _members = <Map<String, Object?>>[
  _member(2205, '이재원', 'class_leader'),
  _member(2208, '박도현', 'cashier'),
  _member(2203, '김서연', 'cashier'),
  _member(2216, '최유진', 'student'),
  _member(2221, '정하늘', 'student', verified: false),
  _member(2224, '한지우', 'student', verified: false),
];

Map<String, Object?> _member(
  int id,
  String name,
  String role, {
  bool verified = true,
}) => {
  'userId': id,
  'name': name,
  'studentNo': '$id',
  'role': role,
  'verified': verified,
};

Future<http.Response> _server(http.Request request) async {
  await Future<void>.delayed(const Duration(milliseconds: 400));
  Object body;
  if (request.method == 'GET') {
    body = {
      'class': {'id': 8, 'grade': 2, 'classNo': 3, 'name': '2학년 3반'},
      'summary': {
        'total': _members.length,
        'verified': _members.where((m) => m['verified'] == true).length,
        'cashiers': _members.where((m) => m['role'] == 'cashier').length,
      },
      'members': _members,
    };
  } else {
    final id = int.parse(request.url.pathSegments[3]);
    final member = _members.firstWhere((m) => m['userId'] == id);
    if (request.url.path.endsWith('/verify')) {
      member['verified'] = true;
    } else {
      member['role'] = (jsonDecode(request.body) as Map)['role'];
    }
    body = member;
  }
  return http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  runApp(
    AppProviders(
      classRepository: ClassRepository(
        ApiClient(baseUrl: 'http://preview', httpClient: MockClient(_server)),
      ),
      child: MaterialApp.router(
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        routerConfig: GoRouter(
          initialLocation: Routes.myClass,
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const Scaffold(),
              routes: [
                GoRoute(
                  path: 'my/class',
                  builder: (context, state) => const ClassMembersPage(
                    classId: 8,
                    canManageCashier: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
