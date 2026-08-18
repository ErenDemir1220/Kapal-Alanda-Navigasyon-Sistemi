// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:acil_cikis_app/models/node.dart';
import 'package:acil_cikis_app/models/edge.dart';
import 'package:acil_cikis_app/models/building.dart';
import 'package:acil_cikis_app/models/floor.dart';
import 'package:acil_cikis_app/services/pathfinding_service.dart';
import 'dart:io';

void main() {
  group('Graf Bağlantılılık Testi', () {
    late Building building;

    setUp(() {
      // JSON dosyalarını oku
      final zeminStr = File('assets/data/zemin_kat.json').readAsStringSync();
      final kat1Str = File('assets/data/kat_1.json').readAsStringSync();
      final merdivenStr = File(
        'assets/data/merdiven_baglantilari.json',
      ).readAsStringSync();

      final zeminJson = json.decode(zeminStr) as Map<String, dynamic>;
      final kat1Json = json.decode(kat1Str) as Map<String, dynamic>;
      final merdivenJson = json.decode(merdivenStr) as Map<String, dynamic>;

      final floors = <int, Floor>{};

      // Zemin kat
      final zeminFloors = zeminJson['floors'] as Map<String, dynamic>;
      for (final entry in zeminFloors.entries) {
        final fn = int.parse(entry.key);
        final fd = entry.value as Map<String, dynamic>;
        floors[fn] = Floor(
          floorNumber: fn,
          nodes: (fd['nodes'] as List)
              .map((n) => Node.fromJson(n, fn))
              .toList(),
          edges: (fd['edges'] as List).map((e) => Edge.fromJson(e)).toList(),
        );
      }

      // 1. kat
      final kat1Floors = kat1Json['floors'] as Map<String, dynamic>;
      for (final entry in kat1Floors.entries) {
        final fn = int.parse(entry.key);
        final fd = entry.value as Map<String, dynamic>;
        floors[fn] = Floor(
          floorNumber: fn,
          nodes: (fd['nodes'] as List)
              .map((n) => Node.fromJson(n, fn))
              .toList(),
          edges: (fd['edges'] as List).map((e) => Edge.fromJson(e)).toList(),
        );
      }

      // Merdiven bağlantıları
      final stairConns = (merdivenJson['stairConnections'] as List)
          .map((sc) => StairConnection.fromJson(sc))
          .toList();

      building = Building(
        name: 'Test',
        floors: floors,
        stairConnections: stairConns,
      );
    });

    test('Tüm 1. kat node\'larından çıkışa yol bulunmalı', () {
      final service = PathfindingService(building);
      final floor1Nodes = building.getNodesOnFloor(1);

      print('\n=== KAT 1 YOL BULMA TESTİ ===');
      print('1. Kat node sayısı: ${floor1Nodes.length}');
      print('Toplam çıkış sayısı: ${building.allExits.length}');
      print('');

      int success = 0, fail = 0;
      for (final node in floor1Nodes) {
        final result = service.findRouteToNearestExit(node.id);
        if (result.success) {
          success++;
          print(
            '✅ ${node.name} (${node.id}) → ${result.path.last.name} | mesafe: ${result.totalDistance} | adım: ${result.steps.length}',
          );
          print(
            '   Rota: ${result.path.map((n) => "${n.name}(K${n.floor})").join(" → ")}',
          );
        } else {
          fail++;
          print(
            '❌ ${node.name} (${node.id}) → YOL BULUNAMADI! ${result.errorMessage}',
          );
        }
      }

      print('\n--- SONUÇ ---');
      print('Başarılı: $success / ${floor1Nodes.length}');
      print('Başarısız: $fail');

      // Her node'un komşu sayısını göster
      print('\n=== KOMŞU ANALİZİ ===');
      for (final node in floor1Nodes) {
        final neighbors = building.getNeighborEdges(node.id);
        print(
          '${node.name}: ${neighbors.length} komşu → ${neighbors.map((e) => building.getNode(e.to)?.name ?? e.to).join(", ")}',
        );
      }

      expect(fail, 0, reason: 'Tüm 1. kat node\'larından çıkışa yol bulunmalı');
    });

    test('Zemin kat node\'larından çıkışa yol bulunmalı', () {
      final service = PathfindingService(building);
      final floor0Nodes = building.getNodesOnFloor(0);

      print('\n=== ZEMİN KAT YOL BULMA TESTİ ===');
      int fail = 0;
      for (final node in floor0Nodes) {
        final result = service.findRouteToNearestExit(node.id);
        if (!result.success) {
          fail++;
          print('❌ ${node.name} (${node.id}) → YOL BULUNAMADI!');
        }
      }
      if (fail == 0) print('✅ Tüm zemin kat node\'larından çıkışa yol var.');
      expect(fail, 0);
    });
  });
}
