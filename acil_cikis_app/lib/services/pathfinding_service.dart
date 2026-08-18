import '../models/node.dart';
import '../models/building.dart';
import 'analytics_service.dart';

/// Rota adımı
class PathStep {
  final Node node;
  final String instruction;
  final bool isFloorChange;

  const PathStep({
    required this.node,
    required this.instruction,
    this.isFloorChange = false,
  });
}

/// Rota sonucu
class RouteResult {
  final List<PathStep> steps;
  final double totalDistance;
  final List<Node> path;
  final bool success;
  final String? errorMessage;

  const RouteResult({
    required this.steps,
    required this.totalDistance,
    required this.path,
    this.success = true,
    this.errorMessage,
  });

  factory RouteResult.error(String message) {
    return RouteResult(
      steps: [],
      totalDistance: 0,
      path: [],
      success: false,
      errorMessage: message,
    );
  }
}

/// Tüm katları ve merdiven bağlantılarını tek graf üzerinde değerlendiren
/// Dijkstra tabanlı yol bulma servisi.
class PathfindingService {
  final Building building;

  PathfindingService(this.building);

  /// Başlangıç noktasından tüm bina grafiğindeki en düşük maliyetli çıkışı bul.
  ///
  /// Merdiven bağlantıları normal kenarlar gibi değerlendirilir. Böylece yerel
  /// olarak en yakın merdiveni seçmek yerine rota, kat geçiş maliyetleri dahil
  /// olmak üzere uçtan uca karşılaştırılır.
  RouteResult findRouteToNearestExit(
    String startNodeId, {
    Set<String> hazardNodes = const {},
  }) {
    final sw = Stopwatch()..start();
    final startNode = building.getNode(startNodeId);

    if (startNode == null) {
      _logFailure(startNodeId, 0, 0, sw.elapsedMicroseconds);
      return RouteResult.error('Başlangıç noktası bulunamadı!');
    }

    if (building.allExits.isEmpty) {
      _logFailure(startNodeId, 0, 0, sw.elapsedMicroseconds);
      return RouteResult.error('Binada çıkış noktası bulunamadı!');
    }

    // Eğer kullanıcının bulunduğu yer yandıysa
    if (hazardNodes.contains(startNodeId)) {
      _logFailure(startNodeId, 0, 0, sw.elapsedMicroseconds);
      return RouteResult.error(
        'Bulunduğunuz nokta tehlike altında, rotalamaya uygun değil!',
      );
    }

    final distances = <String, double>{startNodeId: 0};
    final previous = <String, String>{};
    final visited = <String>{};
    final queue = _PriorityQueue<_QueueEntry>()
      ..add(_QueueEntry(0, startNodeId));
    var hazardsEncountered = 0;
    String? nearestExitId;

    while (!queue.isEmpty) {
      final entry = queue.removeFirst();
      final currentId = entry.nodeId;
      if (!visited.add(currentId)) continue;

      final current = building.getNode(currentId);
      if (current?.isExit == true) {
        nearestExitId = currentId;
        break;
      }

      for (final edge in building.getNeighborEdges(currentId)) {
        if (hazardNodes.contains(edge.to)) {
          hazardsEncountered++;
          continue;
        }

        final candidate = distances[currentId]! + edge.distance;
        if (candidate < (distances[edge.to] ?? double.infinity)) {
          distances[edge.to] = candidate;
          previous[edge.to] = currentId;
          queue.add(_QueueEntry(candidate, edge.to));
        }
      }
    }

    if (nearestExitId == null) {
      sw.stop();
      _logFailure(
        startNodeId,
        visited.length,
        hazardsEncountered,
        sw.elapsedMicroseconds,
      );
      return RouteResult.error('Güvenli bir çıkış rotası bulunamadı!');
    }

    final pathIds = _reconstructFloorPath(startNodeId, nearestExitId, previous);
    if (pathIds == null) {
      sw.stop();
      _logFailure(
        startNodeId,
        visited.length,
        hazardsEncountered,
        sw.elapsedMicroseconds,
      );
      return RouteResult.error('Yol oluşturulamadı!');
    }

    sw.stop();
    final totalDistance = distances[nearestExitId]!;
    final result = _buildResult(pathIds, totalDistance);

    AnalyticsService().logMetric(
      startNodeId: startNodeId,
      success: true,
      totalDistance: totalDistance,
      nodesExpanded: visited.length,
      executionTimeUs: sw.elapsedMicroseconds,
      hazardsEncountered: hazardsEncountered,
    );

    return result;
  }

  void _logFailure(
    String startNodeId,
    int expanded,
    int hazards,
    int executionTimeUs,
  ) {
    AnalyticsService().logMetric(
      startNodeId: startNodeId,
      success: false,
      totalDistance: 0,
      nodesExpanded: expanded,
      executionTimeUs: executionTimeUs,
      hazardsEncountered: hazards,
    );
  }

  /// Dijkstra sonucundan rotayı geri izle.
  List<String>? _reconstructFloorPath(
    String startId,
    String goalId,
    Map<String, String> prev,
  ) {
    if (startId == goalId) return [startId];
    final path = <String>[goalId];
    String cur = goalId;
    int safety = 0;
    while (prev.containsKey(cur)) {
      cur = prev[cur]!;
      path.insert(0, cur);
      safety++;
      if (safety > 1000) return null; // Sonsuz döngü koruması
    }
    if (path.first != startId) return null;
    return path;
  }

  /// Node ID listesinden RouteResult oluştur
  RouteResult _buildResult(List<String> nodeIds, double totalDistance) {
    final path = <Node>[];
    final steps = <PathStep>[];

    int? prevFloor;
    for (int i = 0; i < nodeIds.length; i++) {
      final node = building.getNode(nodeIds[i]);
      if (node == null) continue;
      path.add(node);

      final isFloorChange = prevFloor != null && node.floor != prevFloor;
      String instruction;
      if (i == 0) {
        instruction = '📍 Başlangıç: ${node.name} (${_floorName(node.floor)})';
      } else if (i == nodeIds.length - 1) {
        if (node.isExit) {
          instruction =
              '🚨 ÇIKIŞ: ${node.name}\'a ulaştınız! Binayı terk edin.';
        } else {
          instruction = '🏁 Hedefe ulaştınız: ${node.name}';
        }
      } else if (isFloorChange) {
        final direction = node.floor < prevFloor ? 'inin' : 'çıkın';
        instruction =
            '🪜 Merdivenlerden ${_floorName(node.floor)}\'a $direction → ${node.name}';
      } else if (node.isStair) {
        instruction = '🪜 ${node.name}\'a ilerleyin';
      } else {
        instruction = '➡️ ${node.name}\'a doğru ilerleyin';
      }

      steps.add(
        PathStep(
          node: node,
          instruction: instruction,
          isFloorChange: isFloorChange,
        ),
      );
      prevFloor = node.floor;
    }

    return RouteResult(steps: steps, totalDistance: totalDistance, path: path);
  }

  String _floorName(int floor) {
    if (floor == 0) return 'Zemin Kat';
    if (floor < 0) return '$floor. Bodrum';
    return '$floor. Kat';
  }
}

/// Dijkstra öncelik kuyruğu girdisi.
class _QueueEntry implements Comparable<_QueueEntry> {
  final double distance;
  final String nodeId;
  const _QueueEntry(this.distance, this.nodeId);

  @override
  int compareTo(_QueueEntry other) => distance.compareTo(other.distance);
}

/// Basit binary heap tabanlı Priority Queue
/// Harici paket bağımlılığı gerektirmez.
class _PriorityQueue<T extends Comparable<T>> {
  final List<T> _heap = [];

  bool get isEmpty => _heap.isEmpty;

  void add(T item) {
    _heap.add(item);
    _bubbleUp(_heap.length - 1);
  }

  T removeFirst() {
    final first = _heap.first;
    final last = _heap.removeLast();
    if (_heap.isNotEmpty) {
      _heap[0] = last;
      _bubbleDown(0);
    }
    return first;
  }

  void _bubbleUp(int index) {
    while (index > 0) {
      final parent = (index - 1) ~/ 2;
      if (_heap[index].compareTo(_heap[parent]) >= 0) break;
      _swap(index, parent);
      index = parent;
    }
  }

  void _bubbleDown(int index) {
    while (true) {
      int smallest = index;
      final left = 2 * index + 1;
      final right = 2 * index + 2;
      if (left < _heap.length && _heap[left].compareTo(_heap[smallest]) < 0) {
        smallest = left;
      }
      if (right < _heap.length && _heap[right].compareTo(_heap[smallest]) < 0) {
        smallest = right;
      }
      if (smallest == index) break;
      _swap(index, smallest);
      index = smallest;
    }
  }

  void _swap(int a, int b) {
    final tmp = _heap[a];
    _heap[a] = _heap[b];
    _heap[b] = tmp;
  }
}
