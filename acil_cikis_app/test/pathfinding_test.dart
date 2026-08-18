// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:acil_cikis_app/models/node.dart';
import 'package:acil_cikis_app/models/edge.dart';
import 'package:acil_cikis_app/models/building.dart';
import 'package:acil_cikis_app/models/floor.dart';
import 'package:acil_cikis_app/services/pathfinding_service.dart';

void main() {
  group('Pathfinding Service Tests', () {
    late Building building;
    late PathfindingService service;

    setUp(() {
      // Mock Data Oluşturma

      // ZEMİN KAT (Floor 0)
      // Node'lar: Giris(0), Koridor(1), MerdivenA_0(2), Cikis(3)
      final zeminNodes = [
        Node(
          id: 'z0',
          name: 'Giriş',
          type: NodeType.corridor,
          x: 0,
          y: 0,
          floor: 0,
        ),
        Node(
          id: 'z1',
          name: 'Koridor Z1',
          type: NodeType.corridor,
          x: 10,
          y: 0,
          floor: 0,
        ),
        Node(
          id: 'merdivenA_0',
          name: 'Merdiven A (Zemin)',
          type: NodeType.stair,
          x: 20,
          y: 0,
          floor: 0,
        ),
        Node(
          id: 'ex1',
          name: 'Acil Çıkış',
          type: NodeType.exit,
          x: 30,
          y: 0,
          floor: 0,
        ),
      ];

      // 1. KAT (Floor 1)
      // Node'lar: Oda101(10), Koridor(11), MerdivenA_1(12)
      // DİKKAT: 1. Katta çıkış YOK.
      final kat1Nodes = [
        Node(
          id: 'k1_101',
          name: 'Oda 101',
          type: NodeType.room,
          x: 0,
          y: 0,
          floor: 1,
        ),
        Node(
          id: 'k1_cor1',
          name: 'Koridor 1',
          type: NodeType.corridor,
          x: 10,
          y: 0,
          floor: 1,
        ),
        Node(
          id: 'merdivenA_1',
          name: 'Merdiven A (1. Kat)',
          type: NodeType.stair,
          x: 20,
          y: 0,
          floor: 1,
        ),
      ];

      // ZEMİN KAT BAĞLANTILARI
      final zeminEdges = <Edge>[
        Edge(from: 'z0', to: 'z1', distance: 10),
        Edge(from: 'z1', to: 'merdivenA_0', distance: 10),
        Edge(
          from: 'merdivenA_0',
          to: 'ex1',
          distance: 10,
        ), // Merdiven önünden çıkışa
      ];

      // 1. KAT BAĞLANTILARI
      final kat1Edges = <Edge>[
        Edge(from: 'k1_101', to: 'k1_cor1', distance: 10),
        Edge(from: 'k1_cor1', to: 'merdivenA_1', distance: 10),
      ];

      // MERDİVEN BAĞLANTISI (Doğrudan StairConnection nesnesi olarak)
      final stairConnections = [
        StairConnection(
          stair1Id: 'merdivenA_0',
          stair1Name: 'Merdiven A (Zemin)',
          floor1: 0,
          stair2Id: 'merdivenA_1',
          stair2Name: 'Merdiven A (1. Kat)',
          floor2: 1,
        ),
      ];

      // Mock Building
      building = Building(
        name: 'Test Binası',
        floors: {
          0: Floor(floorNumber: 0, nodes: zeminNodes, edges: zeminEdges),
          1: Floor(floorNumber: 1, nodes: kat1Nodes, edges: kat1Edges),
        },
        stairConnections: stairConnections,
      );

      service = PathfindingService(building);
    });

    test('Aynı kat içinde basit rota bulmalı (Zemin -> Çıkış)', () {
      // Giriş -> ... -> Çıkış
      final result = service.findRouteToNearestExit('z0');

      expect(result.success, isTrue);
      expect(result.path.last.id, 'ex1');
      expect(result.totalDistance, 30); // 10 + 10 + 10
    });

    test('Çok katlı rota bulmalı (1. Kat Oda -> Merdiven -> Zemin -> Çıkış)', () {
      // Oda 101 (Kat 1) -> Çıkış (Zemin)
      // Rota: k1_101 -> k1_cor1 -> merdivenA_1 -> (KAT İNİŞ) -> merdivenA_0 -> ex1

      final result = service.findRouteToNearestExit('k1_101');

      expect(result.success, isTrue, reason: 'Rota bulunmalı');
      expect(result.path.last.isExit, isTrue, reason: 'Son nokta çıkış olmalı');
      expect(result.path.last.floor, 0, reason: 'Çıkış zemin katta olmalı');

      // Rota kontrolü
      final pathIds = result.path.map((n) => n.id).toList();
      print('Bulunan Rota: $pathIds');

      expect(pathIds, contains('merdivenA_1')); // 1. kat merdivenine gitmeli
      expect(pathIds, contains('merdivenA_0')); // Zemin kat merdivenine inmeli

      // Merdiven inişi algılandı mı?
      bool hasFloorChange = result.steps.any((step) => step.isFloorChange);
      expect(
        hasFloorChange,
        isTrue,
        reason: 'Rota adımında kat değişimi işaretlenmeli',
      );
    });

    test('Çıkış olmayan yerden rota isteyince hata dönmeli', () {
      // Tamamen izole bir node ekleyelim (Floor 5)
      final isolatedNode = Node(
        id: 'iso',
        name: 'İzole',
        type: NodeType.room,
        x: 99,
        y: 99,
        floor: 5,
      );

      // Building hack: Yeni bir building oluşturup içine izole katı ekleyelim (mevcut building immutable map kullanıyor olabilir)
      final newFloors = Map<int, Floor>.from(building.floors);
      newFloors[5] = Floor(floorNumber: 5, nodes: [isolatedNode], edges: []);

      final isolatedBuilding = Building(
        name: 'İzole Bina',
        floors: newFloors,
        stairConnections: [],
      );

      final isolatedService = PathfindingService(isolatedBuilding);

      // Zemin kattaki çıkışı bulmaya çalışacak ama bağlantı yok
      final result = isolatedService.findRouteToNearestExit('iso');

      // Beklenen: Başarısız olması (çünkü izole kattan çıkışa yol yok)
      expect(result.success, isFalse);
    });
  });
}
