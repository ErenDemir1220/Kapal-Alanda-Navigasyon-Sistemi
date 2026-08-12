import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/analytics_service.dart';
import '../utils/app_colors.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final AnalyticsService _analytics = AnalyticsService();

  void _copyToClipboard() {
    final csvData = _analytics.exportToCsv();
    Clipboard.setData(ClipboardData(text: csvData));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('✅ T-Test Metrikleri Panoya Kopyalandı (CSV)'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _clearData() {
    setState(() {
      _analytics.clearMetrics();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('🗑️ Tüm metrikler temizlendi.'),
        backgroundColor: AppColors.warning,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final metrics = _analytics.metrics;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('T-Test Performans Analitiği'),
        backgroundColor: AppColors.surface,
        actions: [
          IconButton(
            icon: const Icon(Icons.copy, color: AppColors.primary),
            onPressed: metrics.isNotEmpty ? _copyToClipboard : null,
            tooltip: 'CSV Olarak Kopyala',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            onPressed: metrics.isNotEmpty ? _clearData : null,
            tooltip: 'Metrikleri Temizle',
          ),
        ],
      ),
      body: metrics.isEmpty
          ? const Center(
              child: Text(
                'Henüz algoritma testi yapılmadı.\nHarita üzerinden bir rota çizin.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 16),
              ),
            )
          : Column(
              children: [
                // Özet istatistikler
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: AppColors.surface,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statBox('Toplam Test', '${metrics.length}'),
                      _statBox(
                        'Ort. Süre',
                        '${_analytics.averageExecutionTime.toStringAsFixed(0)}µs',
                      ),
                      _statBox(
                        'Başarı',
                        '%${_analytics.successRate.toStringAsFixed(0)}',
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8.0),
                    itemCount: metrics.length,
                    itemBuilder: (context, index) {
                      final m = metrics[index];
                      return Card(
                        color: AppColors.surface.withValues(alpha: 0.5),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: m.success
                                ? AppColors.success
                                : AppColors.danger,
                            child: Text(
                              '#${m.id}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          title: Text(
                            'Süre: ${m.executionTimeUs}µs | Düğüm: ${m.nodesExpanded}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            'T. Mesafe: ${m.totalDistance.toStringAsFixed(1)}m | Engel Geçildi: ${m.hazardsEncountered}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          trailing: m.success
                              ? const Icon(
                                  Icons.check_circle,
                                  color: AppColors.success,
                                )
                              : const Icon(
                                  Icons.error,
                                  color: AppColors.danger,
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _statBox(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ],
    );
  }
}
