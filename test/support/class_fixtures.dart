import 'dart:convert';

import 'package:bazaar_app/app_providers.dart';
import 'package:bazaar_app/data/api/api_client.dart';
import 'package:bazaar_app/data/repositories/class_repository.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> memberJson(
  int id,
  String name,
  String role, {
  bool verified = true,
}) => {
  'userId': id,
  'name': name,
  'studentNo': '22${id.toString().padLeft(2, '0')}',
  'role': role,
  'verified': verified,
};

/// 반장 1 · 캐셔 2 · 학생 1 · 미확인 2 (모두 6명)
Map<String, Object?> rosterJson() => {
  'class': {'id': 8, 'grade': 2, 'classNo': 3, 'name': '2학년 3반'},
  'summary': {'total': 6, 'verified': 4, 'cashiers': 2},
  'members': [
    memberJson(5, '이재원', 'class_leader'),
    memberJson(8, '박도현', 'cashier'),
    memberJson(3, '김서연', 'cashier'),
    memberJson(16, '최유진', 'student'),
    memberJson(21, '정하늘', 'student', verified: false),
    memberJson(24, '한지우', 'student', verified: false),
  ],
};

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

ClassRepository classRepository(
  Future<http.Response> Function(http.Request request) handler,
) => ClassRepository(
  ApiClient(baseUrl: 'http://test', httpClient: MockClient(handler)),
);

/// 상단 바가 `GoRouter` 를 쓰므로 라우터와 함께 띄웁니다.
Widget classApp(ClassRepository repository, Widget page) => AppProviders(
  classRepository: repository,
  child: MaterialApp.router(
    routerConfig: GoRouter(
      routes: [GoRoute(path: '/', builder: (context, state) => page)],
    ),
  ),
);
