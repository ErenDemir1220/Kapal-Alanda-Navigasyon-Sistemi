import 'dart:convert';
import 'package:flutter/foundation.dart';

class AlgorithmMetric {
  final int id;
  final String startNodeId;
  final bool success;
  final double totalDistance;
  final int nodesExpanded;
  final int executionTimeUs;
  final int hazardsEncountered;
  final DateTime timestamp;

  AlgorithmMetric({
    required this.id,
    required this.startNodeId,
    required this.success,
    required this.totalDistance,
    required this.nodesExpanded,
    required this.executionTimeUs,
    required this.hazardsEncountered,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  String toCsvRow() {
    return '$id,$startNodeId,$success,${totalDistance.toStringAsFixed(2)},$nodesExpanded,$executionTimeUs,$hazardsEncountered,${timestamp.toIso8601String()}';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'startNodeId': startNodeId,
    'success': success,
    'totalDistance': totalDistance,
    'nodesExpanded': nodesExpanded,
    'executionTimeUs': executionTimeUs,
    'hazardsEncountered': hazardsEncountered,
    'timestamp': timestamp.toIso8601String(),
  };

  factory AlgorithmMetric.fromJson(Map<String, dynamic> json) {
    return AlgorithmMetric(
      id: json['id'] as int,
      startNodeId: json['startNodeId'] as String,
      success: json['success'] as bool,
      totalDistance: (json['totalDistance'] as num).toDouble(),
      nodesExpanded: json['nodesExpanded'] as int,
      executionTimeUs: json['executionTimeUs'] as int,
      hazardsEncountered: json['hazardsEncountered'] as int,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

/// Projenin "Hedef 6: Sistem Performansının Test Edilmesi" aşaması için
/// A* algoritmasının performans metriklerini toplayan Singleton servis.
/// Veriler JSON olarak bellekte tutulur ve CSV olarak dışa aktarılabilir.
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();

  factory AnalyticsService() {
    return _instance;
  }

  AnalyticsService._internal();

  final List<AlgorithmMetric> _metrics = [];
  int _counter = 1;

  void logMetric({
    required String startNodeId,
    required bool success,
    required double totalDistance,
    required int nodesExpanded,
    required int executionTimeUs,
    required int hazardsEncountered,
  }) {
    final metric = AlgorithmMetric(
      id: _counter++,
      startNodeId: startNodeId,
      success: success,
      totalDistance: totalDistance,
      nodesExpanded: nodesExpanded,
      executionTimeUs: executionTimeUs,
      hazardsEncountered: hazardsEncountered,
    );
    _metrics.add(metric);
    debugPrint(
      '📊 [Analytics] #${metric.id}: ${executionTimeUs}µs | ${totalDistance.toStringAsFixed(1)}m | Düğüm: $nodesExpanded | Başarılı: $success',
    );
  }

  List<AlgorithmMetric> get metrics => List.unmodifiable(_metrics);

  /// CSV formatında dışa aktar — doğrudan Excel/tez tablosuna yapıştırılabilir
  String exportToCsv() {
    final buffer = StringBuffer();
    buffer.writeln(
      'Deney_No,Baslangic_Dugumu,Basarili,Toplam_Mesafe_m,Taranan_Dugum,Calisma_Suresi_us,Tehlike_Sayisi,Zaman',
    );
    for (var m in _metrics) {
      buffer.writeln(m.toCsvRow());
    }
    return buffer.toString();
  }

  /// JSON formatında dışa aktar — programatik analiz için
  String exportToJson() {
    return jsonEncode(_metrics.map((m) => m.toJson()).toList());
  }

  /// Ortalama çalışma süresi (µs)
  double get averageExecutionTime {
    if (_metrics.isEmpty) return 0;
    return _metrics.map((m) => m.executionTimeUs).reduce((a, b) => a + b) /
        _metrics.length;
  }

  /// Başarı oranı (%)
  double get successRate {
    if (_metrics.isEmpty) return 0;
    return _metrics.where((m) => m.success).length / _metrics.length * 100;
  }

  void clearMetrics() {
    _metrics.clear();
    _counter = 1;
  }
}
