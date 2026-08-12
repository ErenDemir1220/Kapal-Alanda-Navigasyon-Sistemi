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
      name: 'Test',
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

    print('\n╔══════════════════════════════════════════════════════════╗');
    print('║              ÇIKIŞLAR                                    ║');
    print('╚══════════════════════════════════════════════════════════╝');
    for (final exit in building.allExits) {
      print('${exit.name}(K${exit.floor}) [${exit.x},${exit.y}]');
    }

    // Test: Merdiven 4 (K1) - orta-alt bölge
    print('\n╔══════════════════════════════════════════════════════════╗');
    print('║    TEST: Merdiven 4 (Kat 1) → En Yakın Çıkış            ║');
    print('╚══════════════════════════════════════════════════════════╝');

    final result = service.findRouteToNearestExit('stair_1_1770732561645');
    print(
      'Sonuç: ${result.success ? "✅" : "❌"} mesafe: ${result.totalDistance}',
    );
    print(
      'Rota: ${result.path.map((n) => "${n.name}(K${n.floor})[${n.x},${n.y}]").join(" → ")}',
    );

    // Test: Merdiven 1 (K1) - sol-alt bölge
    print('\n╔══════════════════════════════════════════════════════════╗');
    print('║    TEST: Merdiven 1 (Kat 1) → En Yakın Çıkış            ║');
    print('╚══════════════════════════════════════════════════════════╝');

    final result2 = service.findRouteToNearestExit('stair_1_1770732558651');
    print(
      'Sonuç: ${result2.success ? "✅" : "❌"} mesafe: ${result2.totalDistance}',
    );
    print(
      'Rota: ${result2.path.map((n) => "${n.name}(K${n.floor})[${n.x},${n.y}]").join(" → ")}',
    );

    // Test: Koridor 11 (K1) - orta bölge
    print('\n╔══════════════════════════════════════════════════════════╗');
    print('║    TEST: Koridor 11 (Kat 1) → En Yakın Çıkış            ║');
    print('╚══════════════════════════════════════════════════════════╝');

    final result3 = service.findRouteToNearestExit('corridor_1_1770732577023');
    print(
      'Sonuç: ${result3.success ? "✅" : "❌"} mesafe: ${result3.totalDistance}',
    );
    print(
      'Rota: ${result3.path.map((n) => "${n.name}(K${n.floor})[${n.x},${n.y}]").join(" → ")}',
    );

    // Her node için komşu edge bilgisi
    print('\n╔══════════════════════════════════════════════════════════╗');
    print('║    ZEMİN KAT ÇIKIŞ MESAFELERI (her merdivenden)          ║');
    print('╚══════════════════════════════════════════════════════════╝');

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
