/// Nokta tipi enum
enum NodeType {
  room,
  corridor,
  stair,
  exit;

  static NodeType fromString(String type) {
    switch (type) {
      case 'room':
        return NodeType.room;
      case 'corridor':
        return NodeType.corridor;
      case 'stair':
        return NodeType.stair;
      case 'exit':
        return NodeType.exit;
      default:
        return NodeType.corridor;
    }
  }

  String get displayName {
    switch (this) {
      case NodeType.room:
        return 'Oda';
      case NodeType.corridor:
        return 'Koridor';
      case NodeType.stair:
        return 'Merdiven';
      case NodeType.exit:
        return 'Çıkış';
    }
  }

  String get icon {
    switch (this) {
      case NodeType.room:
        return '🚪';
      case NodeType.corridor:
        return '•';
      case NodeType.stair:
        return '🪜';
      case NodeType.exit:
        return '🚨';
    }
  }
}

/// Bina graf yapısındaki bir düğüm (nokta)
class Node {
  final String id;
  final String name;
  final NodeType type;
  final double x;
  final double y;
  final int floor;

  const Node({
    required this.id,
    required this.name,
    required this.type,
    required this.x,
    required this.y,
    required this.floor,
  });

  factory Node.fromJson(Map<String, dynamic> json, int floor) {
    return Node(
      id: json['id'] as String,
      name: json['name'] as String,
      type: NodeType.fromString(json['type'] as String),
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      floor: floor,
    );
  }

  bool get isExit => type == NodeType.exit;
  bool get isStair => type == NodeType.stair;

  @override
  String toString() => '$name (Kat $floor)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Node && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
