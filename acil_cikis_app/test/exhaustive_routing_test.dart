// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:acil_cikis_app/models/node.dart';
import 'package:acil_cikis_app/models/edge.dart';
import 'package:acil_cikis_app/models/building.dart';
import 'package:acil_cikis_app/models/floor.dart';
import 'package:acil_cikis_app/services/pathfinding_service.dart';

/// Independent reference Dijkstra solver for verification oracle
class ReferenceDijkstraOracle {
  final Building building;

  ReferenceDijkstraOracle(this.building);

  /// Computes the exact ground-truth shortest path to the closest exit
  ({bool reachable, double minDistance, String? exitId, List<String> path})
      findShortestPathToExit(
    String startNodeId, {
    Set<String> hazardNodes = const {},
  }) {
    if (hazardNodes.contains(startNodeId)) {
      return (
        reachable: false,
        minDistance: double.infinity,
        exitId: null,
        path: <String>[],
      );
    }

    final start = building.getNode(startNodeId);
    if (start == null) {
      return (
        reachable: false,
        minDistance: double.infinity,
        exitId: null,
        path: <String>[],
      );
    }

    final dist = <String, double>{startNodeId: 0.0};
    final prev = <String, String>{};
    final unvisited = <String>{};

    for (final node in building.allNodes) {
      if (!hazardNodes.contains(node.id)) {
        unvisited.add(node.id);
        if (node.id != startNodeId) {
          dist[node.id] = double.infinity;
        }
      }
    }

    while (unvisited.isNotEmpty) {
      // Find unvisited node with smallest dist
      String? u;
      double minD = double.infinity;
      for (final nId in unvisited) {
        final d = dist[nId] ?? double.infinity;
        if (d < minD) {
          minD = d;
          u = nId;
        }
      }

      if (u == null || minD == double.infinity) break;
      unvisited.remove(u);

      for (final edge in building.getNeighborEdges(u)) {
        if (hazardNodes.contains(edge.to) || !unvisited.contains(edge.to)) {
          continue;
        }
        final alt = dist[u]! + edge.distance;
        if (alt < (dist[edge.to] ?? double.infinity)) {
          dist[edge.to] = alt;
          prev[edge.to] = u;
        }
      }
    }

    // Find the exit with the minimum distance
    String? bestExitId;
    double bestExitDist = double.infinity;

    for (final exit in building.allExits) {
      if (hazardNodes.contains(exit.id)) continue;
      final d = dist[exit.id] ?? double.infinity;
      if (d < bestExitDist) {
        bestExitDist = d;
        bestExitId = exit.id;
      }
    }

    if (bestExitId == null || bestExitDist == double.infinity) {
      return (
        reachable: false,
        minDistance: double.infinity,
        exitId: null,
        path: <String>[],
      );
    }

    // Reconstruct path
    final path = <String>[bestExitId];
    var curr = bestExitId;
    while (curr != startNodeId && prev.containsKey(curr)) {
      curr = prev[curr]!;
      path.insert(0, curr);
    }

    return (
      reachable: true,
      minDistance: bestExitDist,
      exitId: bestExitId,
      path: path,
    );
  }
}

void main() {
  group('Exhaustive 40-Node Whole-Building Routing Oracle Verification', () {
    late Building building;
    late PathfindingService service;
    late ReferenceDijkstraOracle oracle;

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
      for (final entry
          in (zeminJson['floors'] as Map<String, dynamic>).entries) {
        final fn = int.parse(entry.key);
        final fd = entry.value as Map<String, dynamic>;
        floors[fn] = Floor(
          floorNumber: fn,
          nodes:
              (fd['nodes'] as List).map((n) => Node.fromJson(n, fn)).toList(),
          edges: (fd['edges'] as List).map((e) => Edge.fromJson(e)).toList(),
        );
      }
      for (final entry in (kat1Json['floors'] as Map<String, dynamic>).entries) {
        final fn = int.parse(entry.key);
        final fd = entry.value as Map<String, dynamic>;
        floors[fn] = Floor(
          floorNumber: fn,
          nodes:
              (fd['nodes'] as List).map((n) => Node.fromJson(n, fn)).toList(),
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

      service = PathfindingService(building);
      oracle = ReferenceDijkstraOracle(building);
    });

    test('Verify total node count and exits', () {
      final floor0Nodes = building.getNodesOnFloor(0);
      final floor1Nodes = building.getNodesOnFloor(1);
      expect(floor0Nodes.length, 21, reason: 'Floor 0 must have 21 nodes');
      expect(floor1Nodes.length, 19, reason: 'Floor 1 must have 19 nodes');
      expect(building.allNodes.length, 40, reason: 'Total nodes must be 40');
      expect(building.allExits.length, 2, reason: 'Total exits must be 2');
    });

    test('Exhaustively test all 40 nodes against independent reference oracle',
        () {
      int testedCount = 0;
      int mismatchCount = 0;
      final mismatches = <String>[];

      for (final node in building.allNodes) {
        testedCount++;
        final appResult = service.findRouteToNearestExit(node.id);
        final oracleResult = oracle.findShortestPathToExit(node.id);

        // 1. Check reachability match
        if (appResult.success != oracleResult.reachable) {
          mismatchCount++;
          mismatches.add(
            'Node ${node.id} (${node.name}, K${node.floor}): Reachability mismatch (app=${appResult.success}, oracle=${oracleResult.reachable})',
          );
          continue;
        }

        if (oracleResult.reachable) {
          // 2. Compare total distance
          final diff = (appResult.totalDistance - oracleResult.minDistance).abs();
          if (diff > 0.001) {
            mismatchCount++;
            mismatches.add(
              'Node ${node.id} (${node.name}, K${node.floor}): Cost mismatch (app=${appResult.totalDistance}, oracle=${oracleResult.minDistance})',
            );
          }

          // 3. Verify path validity & continuity
          expect(appResult.path.first.id, node.id,
              reason: 'Path must start at query node');
          expect(appResult.path.last.isExit, isTrue,
              reason: 'Path must terminate at exit');

          for (int i = 0; i < appResult.path.length - 1; i++) {
            final fromId = appResult.path[i].id;
            final toId = appResult.path[i + 1].id;
            final neighbors = building.getNeighborEdges(fromId);
            final hasEdge = neighbors.any((e) => e.to == toId);
            expect(hasEdge, isTrue,
                reason:
                    'Step from $fromId to $toId must be a valid graph edge');
          }

          // 4. Verify step counts match node path length
          expect(appResult.steps.length, appResult.path.length);
        }
      }

      print('Exhaustive Route Oracle Results:');
      print('  Total starting nodes tested: $testedCount / 40');
      print('  Shortest-path mismatches: $mismatchCount');
      if (mismatches.isNotEmpty) {
        for (final m in mismatches) {
          print('  - $m');
        }
      }

      expect(testedCount, 40);
      expect(mismatchCount, 0,
          reason: 'All 40 nodes must match the reference shortest-path cost');
    });

    test('Start-at-exit returns cost 0 and single-step path', () {
      for (final exit in building.allExits) {
        final result = service.findRouteToNearestExit(exit.id);
        expect(result.success, isTrue);
        expect(result.totalDistance, 0.0);
        expect(result.path.length, 1);
        expect(result.path.first.id, exit.id);
      }
    });

    test('Dynamic hazard routing successfully bypasses blocked nodes', () {
      const testStartId = 'room_1_201';
      final normalResult = service.findRouteToNearestExit(testStartId);
      expect(normalResult.success, isTrue);

      // Block the immediate next step in the normal path
      final blockedNodeId = normalResult.path[1].id;
      final detourResult = service.findRouteToNearestExit(
        testStartId,
        hazardNodes: {blockedNodeId},
      );
      final oracleDetour = oracle.findShortestPathToExit(
        testStartId,
        hazardNodes: {blockedNodeId},
      );

      expect(detourResult.success, oracleDetour.reachable);
      if (detourResult.success) {
        expect(
          (detourResult.totalDistance - oracleDetour.minDistance).abs() < 0.001,
          isTrue,
        );
        expect(
          detourResult.path.any((n) => n.id == blockedNodeId),
          isFalse,
          reason: 'Detour path must not contain hazard node',
        );
      }
    });

    test('Unreachable state handling when all exits are blocked', () {
      final allExitIds = building.allExits.map((e) => e.id).toSet();
      final result = service.findRouteToNearestExit(
        'corr_0_1',
        hazardNodes: allExitIds,
      );
      expect(result.success, isFalse);
      expect(result.errorMessage, contains('Güvenli bir çıkış rotası bulunamadı'));
    });

    test('Hazard on start node returns appropriate error', () {
      const startId = 'corr_0_1';
      final result = service.findRouteToNearestExit(
        startId,
        hazardNodes: {startId},
      );
      expect(result.success, isFalse);
      expect(result.errorMessage, contains('tehlike altında'));
    });
  });
}
