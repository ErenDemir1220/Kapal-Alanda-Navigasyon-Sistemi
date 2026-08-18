// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:acil_cikis_app/models/node.dart';
import 'package:acil_cikis_app/models/edge.dart';
import 'package:acil_cikis_app/models/building.dart';
import 'package:acil_cikis_app/models/floor.dart';
import 'package:acil_cikis_app/services/pathfinding_service.dart';

void main() {
  late Building building;

  setUp(() {
    final zeminStr = File('assets/data/zemin_kat.json').readAsStringSync();
    final kat1Str = File('assets/data/kat_1.json').readAsStringSync();
    final merdivenStr = File(
      'assets/data/merdiven_baglantilari.json',
    ).readAsStringSync();

    final zeminJson = json.decode(zeminStr) as Map<String, dynamic>;
    final kat1Json = json.decode(kat1Str) as Map<String, dynamic>;
    final merdivenJson = json.decode(merdivenStr) as Map<String, dynamic>;

    final floors = <int, Floor>{};
    for (final entry in (zeminJson['floors'] as Map<String, dynamic>).entries) {
      final fn = int.parse(entry.key);
      final fd = entry.value as Map<String, dynamic>;
      floors[fn] = Floor(
        floorNumber: fn,
        nodes: (fd['nodes'] as List).map((n) => Node.fromJson(n, fn)).toList(),
        edges: (fd['edges'] as List).map((e) => Edge.fromJson(e)).toList(),
      );
    }
    for (final entry in (kat1Json['floors'] as Map<String, dynamic>).entries) {
      final fn = int.parse(entry.key);
      final fd = entry.value as Map<String, dynamic>;
      floors[fn] = Floor(
        floorNumber: fn,
        nodes: (fd['nodes'] as List).map((n) => Node.fromJson(n, fn)).toList(),
        edges: (fd['edges'] as List).map((e) => Edge.fromJson(e)).toList(),
      );
    }

    final stairConns = (merdivenJson['stairConnections'] as List)
        .map((sc) => StairConnection.fromJson(sc))
        .toList();

    building = Building(
      name: 'Demo Building',
      floors: floors,
      stairConnections: stairConns,
    );
  });

  test('DEBUG: Her merdiven seçeneğini karşılaştır', () {
    final service = PathfindingService(building);

    // Kat 1 merdivenlerini ve çıkışları listele
    print('\n╔══════════════════════════════════════════════════════════╗');
    print('║              MERDİVEN BAĞLANTILARI                      ║');
    print('╚══════════════════════════════════════════════════════════╝');

    for (final conn in building.stairConnections) {
      final s1 = building.getNode(conn.stair1Id);
      final s2 = building.getNode(conn.stair2Id);
      print(
        '${s1?.name}(K${conn.floor1}) [${s1?.x},${s1?.y}] ↔ ${s2?.name}(K${conn.floor2}) [${s2?.x},${s2?.y}]',
      );
    }

    // Test: Merdiven 1 (Kat 1)
    final result = service.findRouteToNearestExit('stair_1_1');
    print(
      'Sonuç: ${result.success ? "✅" : "❌"} mesafe: ${result.totalDistance}',
    );

    // Zemin kat merdivenleri
    final zeminStairs = building.getNodesOnFloor(0).where((n) => n.isStair);
    for (final stair in zeminStairs) {
      final r = service.findRouteToNearestExit(stair.id);
      print(
        '${stair.name}(K0)[${stair.x},${stair.y}] → ${r.success ? "${r.path.last.name} mesafe:${r.totalDistance}" : "YOL YOK"}',
      );
    }

    expect(result.success, true);
  });
}
