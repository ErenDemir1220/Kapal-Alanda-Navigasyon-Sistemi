/// İki düğüm arasındaki bağlantı (kenar)
class Edge {
  final String from;
  final String to;
  final double distance;
  final bool isStairConnection;

  const Edge({
    required this.from,
    required this.to,
    required this.distance,
    this.isStairConnection = false,
  });

  factory Edge.fromJson(Map<String, dynamic> json) {
    return Edge(
      from: json['from'] as String,
      to: json['to'] as String,
      distance: (json['distance'] as num).toDouble(),
    );
  }

  @override
  String toString() => '$from → $to ($distance)';
}
