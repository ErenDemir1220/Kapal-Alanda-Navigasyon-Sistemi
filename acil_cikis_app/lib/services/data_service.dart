import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/node.dart';
import '../models/edge.dart';
import '../models/floor.dart';
import '../models/building.dart';
import 'sync_service.dart';

/// JSON dosyalarından bina verilerini yükleyen servis
///
/// İki JSON formatını destekler:
/// 1. Yeni format: {"floors": {"0": {"nodes": [...], "edges": [...]}}}
/// 2. Eski format: {"nodes": [...], "edges": [...]}
class DataService {
  static Future<Building> loadBuilding() async {
    // Üç veri kaynağını PARALEL olarak çek (sequential değil).
    // İnternette ise ~3sn, yoksa fallback ile ~0sn.
    final results = await Future.wait([
      SyncService.fetchCloudData(SyncService.remoteZeminKatUrl),
      SyncService.fetchCloudData(SyncService.remoteKat1Url),
      SyncService.fetchCloudData(SyncService.remoteBaglantiUrl),
    ]);

    final zeminKatJson =
        results[0] ?? await _loadJsonAsset('assets/data/zemin_kat.json');
    final kat1Json =
        results[1] ?? await _loadJsonAsset('assets/data/kat_1.json');
    final baglantiJson =
        results[2] ??
        await _loadJsonAsset('assets/data/merdiven_baglantilari.json');

    // Katları parse et
    final floors = <int, Floor>{};

    // Her JSON dosyasını akıllı şekilde parse et (her iki formatı da destekler)
    _parseFloorJson(zeminKatJson, floors, fallbackFloor: 0);
    _parseFloorJson(kat1Json, floors, fallbackFloor: 1);

    // Merdiven bağlantılarını parse et
    final stairConnectionsList =
        (baglantiJson['stairConnections'] as List<dynamic>)
            .map((sc) => StairConnection.fromJson(sc as Map<String, dynamic>))
            .toList();

    return Building(
      name: 'Biruni Üniversitesi',
      floors: floors,
      stairConnections: stairConnectionsList,
    );
  }

  /// JSON dosyasını akıllı şekilde parse et — her iki formatı da destekler
  ///
  /// Yeni format: {"floors": {"0": {"nodes": [...], "edges": [...]}}}
  /// Eski format: {"nodes": [...], "edges": [...]}
  static void _parseFloorJson(
    Map<String, dynamic> json,
    Map<int, Floor> floors, {
    required int fallbackFloor,
  }) {
    if (json.containsKey('floors')) {
      // Yeni format: {floors: {N: {...}}}
      final floorsMap = json['floors'] as Map<String, dynamic>;
      for (final entry in floorsMap.entries) {
        final floorNumber = int.parse(entry.key);
        final floorData = entry.value as Map<String, dynamic>;
        floors[floorNumber] = _parseFloor(floorData, floorNumber);
      }
    } else if (json.containsKey('nodes') && json.containsKey('edges')) {
      // Eski format: {nodes: [...], edges: [...]}
      final floorNumber = (json['floor'] as int?) ?? fallbackFloor;
      floors[floorNumber] = _parseFloor(json, floorNumber);
    }
  }

  /// Tek bir kat verisini parse et
  static Floor _parseFloor(Map<String, dynamic> floorData, int floorNumber) {
    final nodes = (floorData['nodes'] as List<dynamic>)
        .map((n) => Node.fromJson(n as Map<String, dynamic>, floorNumber))
        .toList();

    final edges = (floorData['edges'] as List<dynamic>)
        .map((e) => Edge.fromJson(e as Map<String, dynamic>))
        .toList();

    return Floor(floorNumber: floorNumber, nodes: nodes, edges: edges);
  }

  /// Asset'ten JSON dosyası oku
  static Future<Map<String, dynamic>> _loadJsonAsset(String path) async {
    final jsonString = await rootBundle.loadString(path);
    return json.decode(jsonString) as Map<String, dynamic>;
  }
}
