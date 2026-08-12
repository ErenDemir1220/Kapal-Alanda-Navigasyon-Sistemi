import 'node.dart';
import 'edge.dart';

/// Bir kat planı
class Floor {
  final int floorNumber;
  final List<Node> nodes;
  final List<Edge> edges;

  const Floor({
    required this.floorNumber,
    required this.nodes,
    required this.edges,
  });

  String get displayName {
    if (floorNumber == 0) return 'Zemin Kat';
    if (floorNumber < 0) return '$floorNumber. Bodrum';
    return '$floorNumber. Kat';
  }

  List<Node> get stairs => nodes.where((n) => n.isStair).toList();
  List<Node> get exits => nodes.where((n) => n.isExit).toList();
}
