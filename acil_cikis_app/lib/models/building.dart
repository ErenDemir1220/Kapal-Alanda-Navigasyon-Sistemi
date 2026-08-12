import 'node.dart';
import 'edge.dart';
import 'floor.dart';

/// Merdiven bağlantısı (katlar arası)
class StairConnection {
  final String stair1Id;
  final String stair1Name;
  final int floor1;
  final String stair2Id;
  final String stair2Name;
  final int floor2;

  const StairConnection({
    required this.stair1Id,
    required this.stair1Name,
    required this.floor1,
    required this.stair2Id,
    required this.stair2Name,
    required this.floor2,
  });

  factory StairConnection.fromJson(Map<String, dynamic> json) {
    return StairConnection(
      stair1Id: json['stair1Id'] as String,
      stair1Name: json['stair1Name'] as String,
      floor1: json['floor1'] as int,
      stair2Id: json['stair2Id'] as String,
      stair2Name: json['stair2Name'] as String,
      floor2: json['floor2'] as int,
    );
  }
}

/// Bina modeli - tüm katları ve bağlantıları birleştiren graf yapısı
class Building {
  final String name;
  final Map<int, Floor> floors;
  final List<StairConnection> stairConnections;

  // Birleşik graf: tüm node'lar ve edge'ler
  late final Map<String, Node> _nodeMap;
  late final Map<String, List<Edge>> _adjacencyList;

  Building({
    required this.name,
    required this.floors,
    required this.stairConnections,
  }) {
    _buildGraph();
  }

  /// Tüm katları ve merdiven bağlantılarını tek bir graf yapısına dönüştür
  void _buildGraph() {
    _nodeMap = {};
    _adjacencyList = {};

    // Tüm katların node'larını ekle
    for (final floor in floors.values) {
      for (final node in floor.nodes) {
        _nodeMap[node.id] = node;
        _adjacencyList[node.id] = [];
      }
    }

    // Tüm katların edge'lerini ekle
    for (final floor in floors.values) {
      for (final edge in floor.edges) {
        _adjacencyList[edge.from]?.add(edge);
        // Çift yönlü bağlantı
        _adjacencyList[edge.to]?.add(
          Edge(from: edge.to, to: edge.from, distance: edge.distance),
        );
      }
    }

    // Merdiven bağlantılarını ekle (katlar arası)
    for (final conn in stairConnections) {
      const stairDistance = 50.0; // Merdiven geçiş maliyeti
      _adjacencyList[conn.stair1Id]?.add(
        Edge(
          from: conn.stair1Id,
          to: conn.stair2Id,
          distance: stairDistance,
          isStairConnection: true,
        ),
      );
      _adjacencyList[conn.stair2Id]?.add(
        Edge(
          from: conn.stair2Id,
          to: conn.stair1Id,
          distance: stairDistance,
          isStairConnection: true,
        ),
      );
    }
  }

  /// Node ID'sine göre node bul
  Node? getNode(String id) => _nodeMap[id];

  /// Bir node'un komşu edge'lerini getir
  List<Edge> getNeighborEdges(String nodeId) => _adjacencyList[nodeId] ?? [];

  /// Tüm node'ları getir
  List<Node> get allNodes => _nodeMap.values.toList();

  /// Tüm çıkış noktalarını getir
  List<Node> get allExits => _nodeMap.values.where((n) => n.isExit).toList();

  /// Belirli bir kattaki node'ları getir
  List<Node> getNodesOnFloor(int floor) =>
      _nodeMap.values.where((n) => n.floor == floor).toList();
}
