import 'dart:math';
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

/// Yol bulma servisi — Kat Bazlı Hiyerarşik Dijkstra
///
/// Her kat için ayrı Dijkstra çalıştırır:
/// 1. Başlangıç katında → tüm merdiven ve çıkışlara en kısa yol
/// 2. Her merdiven için → karşı kata geçiş → o katta en yakın çıkışa yol
/// 3. Tüm seçenekler karşılaştırılır → global en kısa rota seçilir
class PathfindingService {
  final Building building;

  PathfindingService(this.building);

  /// Başlangıç noktasından en uygun çıkışa rota bul
  /// Kullanıcının isteği: "Algoritma her kat için ayrı ayrı çalışıp...
  /// hangi kata indiyse o noktadan başlaması gerekiyor."
  /// Bu nedenle her adımda BULUNDUĞU KATTAKİ en yakın merdiven veya çıkışı hedefler.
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

    List<String> fullPathIds = [];
    double totalDistance = 0;
    String currentNodeId = startNodeId;
    Set<int> visitedFloors = {};

    // Metrik takibi
    int totalNodesExpanded = 0;
    int totalHazardsEncountered = 0;

    // Sonsuz döngü koruması
    int safetyLimit = 0;

    while (safetyLimit < 20) {
      safetyLimit++;
      final current = building.getNode(currentNodeId);
      if (current == null) return RouteResult.error('Düğüm bulunamadı!');

      int currentFloor = current.floor;
      visitedFloors.add(currentFloor);

      // Sadece bu kattaki hedeflere Heuristic A* Araması
      final floorResult = _aStarOnFloor(
        currentNodeId,
        currentFloor,
        hazardNodes,
      );

      totalNodesExpanded += floorResult.nodesExpanded;
      totalHazardsEncountered += floorResult.hazardsEncountered;

      double bestLocalDist = double.infinity;
      String? bestTargetId;
      bool targetIsExit = false;
      String? nextFloorStartNodeId;

      bool hasReachableExitOnFloor = false;

      // 1. Bu kattaki çıkışları kontrol et
      for (final exit in building.allExits.where(
        (e) => e.floor == currentFloor,
      )) {
        final dist = floorResult.dist[exit.id];
        if (dist != null) {
          hasReachableExitOnFloor = true;
          if (dist < bestLocalDist) {
            bestLocalDist = dist;
            bestTargetId = exit.id;
            targetIsExit = true;
            nextFloorStartNodeId = null;
          }
        }
      }

      // 2. Eğer çıkış ulaşılamıyorsa, merdivenlere yönel
      if (!hasReachableExitOnFloor) {
        for (final conn in building.stairConnections) {
          String? localStair;
          String? remoteStair;
          int? remoteFloor;

          if (conn.floor1 == currentFloor) {
            localStair = conn.stair1Id;
            remoteStair = conn.stair2Id;
            remoteFloor = conn.floor2;
          } else if (conn.floor2 == currentFloor) {
            localStair = conn.stair2Id;
            remoteStair = conn.stair1Id;
            remoteFloor = conn.floor1;
          }

          if (localStair == null || remoteStair == null || remoteFloor == null)
            continue;
          if (visitedFloors.contains(remoteFloor)) continue;

          // Sadece daha alt katlara inmeye öncelik ver (Acil durumda yukarı çıkılmaz, yeraltı hariç)
          // Binanın yapısına göre: Eğer 0'dan büyük kattaysek sadece aşağı in.
          if (currentFloor > 0 && remoteFloor > currentFloor) continue;
          // Eğer 0'dan küçük kattaysek (bodrum), sadece yukarı çık.
          if (currentFloor < 0 && remoteFloor < currentFloor) continue;

          final dist = floorResult.dist[localStair];
          if (dist != null && dist < bestLocalDist) {
            bestLocalDist = dist;
            bestTargetId = localStair;
            targetIsExit = false;
            nextFloorStartNodeId = remoteStair;
          }
        }
      }

      if (bestTargetId == null) {
        sw.stop();
        _logFailure(
          startNodeId,
          totalNodesExpanded,
          totalHazardsEncountered,
          sw.elapsedMicroseconds,
        );
        return RouteResult.error(
          'Çıkışa veya başka bir kata giden yol bulunamadı!',
        );
      }

      // Bulduğumuz hedefe giden yolu ekle
      final pathIds = _reconstructFloorPath(
        currentNodeId,
        bestTargetId,
        floorResult.prev,
      );
      if (pathIds == null) {
        sw.stop();
        _logFailure(
          startNodeId,
          totalNodesExpanded,
          totalHazardsEncountered,
          sw.elapsedMicroseconds,
        );
        return RouteResult.error('Yol oluşturulamadı!');
      }

      if (fullPathIds.isNotEmpty) {
        // İlk eleman zaten önceki merdivenden eklendiği için atlıyoruz
        fullPathIds.addAll(pathIds.skip(1));
      } else {
        fullPathIds.addAll(pathIds);
      }

      totalDistance += bestLocalDist;

      if (targetIsExit) {
        // Çıkışa ulaştık!
        break;
      } else {
        // Merdiven hedefine ulaşıldı. Karşı kata geçiş yap.
        const stairCost = 50.0;
        totalDistance += stairCost;

        // Karşı kattaki merdiveni listeye ekle
        fullPathIds.add(nextFloorStartNodeId!);
        currentNodeId = nextFloorStartNodeId;
      }
    }

    if (safetyLimit >= 20) {
      sw.stop();
      _logFailure(
        startNodeId,
        totalNodesExpanded,
        totalHazardsEncountered,
        sw.elapsedMicroseconds,
      );
      return RouteResult.error(
        'Fazla kat geçişi tespit edildi (Sonsuz Döngü?)',
      );
    }

    sw.stop();
    final result = _buildResult(fullPathIds, totalDistance);

    // Başarılı Rota Loglaması
    AnalyticsService().logMetric(
      startNodeId: startNodeId,
      success: true,
      totalDistance: totalDistance,
      nodesExpanded: totalNodesExpanded,
      executionTimeUs: sw.elapsedMicroseconds,
      hazardsEncountered: totalHazardsEncountered,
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

  /// Tek bir kat üzerinde A* Algoritması — sadece o kattaki node'lar üzerinde çalışır ve engelleri aşar
  _FloorAStarResult _aStarOnFloor(
    String startId,
    int floor,
    Set<String> hazardNodes,
  ) {
    int expandedCount = 0;
    int hazardsCount = 0;

    if (hazardNodes.contains(startId)) return _FloorAStarResult({}, {}, 0, 0);

    final gScore = <String, double>{startId: 0};
    final fScore = <String, double>{startId: 0};
    final prev = <String, String>{};
    final visited = <String>{};

    // Sadece bu kattaki node'ların ID'leri
    final floorNodeIds = building
        .getNodesOnFloor(floor)
        .map((n) => n.id)
        .toSet();
    if (!floorNodeIds.contains(startId)) {
      return _FloorAStarResult(gScore, prev, expandedCount, hazardsCount);
    }

    // Heuristic (Sezgisel) Fonksiyon için potansiyel hedefler
    final targets = building
        .getNodesOnFloor(floor)
        .where((n) => n.isExit || n.isStair)
        .toList();

    double heuristic(String nodeId) {
      final node = building.getNode(nodeId);
      if (node == null || targets.isEmpty) return 0;
      double minH = double.infinity;
      for (final t in targets) {
        final dx = node.x - t.x;
        final dy = node.y - t.y;
        final distSq = dx * dx + dy * dy;
        if (distSq < minH) minH = distSq;
      }
      return sqrt(minH); // Öklid Uzaklığı
    }

    final pq = _PriorityQueue<_AStarEntry>();
    gScore[startId] = 0;
    fScore[startId] = heuristic(startId);
    pq.add(_AStarEntry(fScore[startId]!, startId));

    while (!pq.isEmpty) {
      final entry = pq.removeFirst();
      final currentId = entry.nodeId;

      if (visited.contains(currentId)) continue;
      visited.add(currentId);
      expandedCount++;

      // Sadece AYNI KATTAKİ komşuları değerlendir (merdiven bağlantılarını atla)
      for (final edge in building.getNeighborEdges(currentId)) {
        // Merdiven bağlantılarını (katlar arası) atla
        if (edge.isStairConnection) continue;
        // Farklı kattaki node'ları atla
        if (!floorNodeIds.contains(edge.to)) continue;
        // DİNAMİK ENGEL: Eğer hedef node bir yangın/göçük alanındaysa PAS GEÇ (Cost = Infinity)
        if (hazardNodes.contains(edge.to)) {
          hazardsCount++;
          continue;
        }

        final tentative_gScore =
            (gScore[currentId] ?? double.infinity) + edge.distance;

        if (tentative_gScore < (gScore[edge.to] ?? double.infinity)) {
          prev[edge.to] = currentId;
          gScore[edge.to] = tentative_gScore;
          fScore[edge.to] = tentative_gScore + heuristic(edge.to);

          if (!visited.contains(edge.to)) {
            pq.add(_AStarEntry(fScore[edge.to]!, edge.to));
          }
        }
      }
    }

    return _FloorAStarResult(gScore, prev, expandedCount, hazardsCount);
  }

  /// Dijkstra sonucundan rotayı geri izle (tek kat)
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

/// Tek kat A* sonucu
class _FloorAStarResult {
  final Map<String, double>
  dist; // gScore tutuyoruz aslında hedefi kontrol etmek için
  final Map<String, String> prev;
  final int nodesExpanded;
  final int hazardsEncountered;
  const _FloorAStarResult(
    this.dist,
    this.prev,
    this.nodesExpanded,
    this.hazardsEncountered,
  );
}

/// A* için priority queue girdisi
class _AStarEntry implements Comparable<_AStarEntry> {
  final double fScore;
  final String nodeId;
  const _AStarEntry(this.fScore, this.nodeId);

  @override
  int compareTo(_AStarEntry other) => fScore.compareTo(other.fScore);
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
