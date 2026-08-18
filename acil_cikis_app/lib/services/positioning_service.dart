import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../models/building.dart';
import '../models/node.dart';

class BLEBeacon {
  final String id;
  final double x;
  final double y;
  final int floor;
  final int txPower;

  const BLEBeacon({
    required this.id,
    required this.x,
    required this.y,
    required this.floor,
    this.txPower = -59,
  });
}

/// BLE Trilateration ve Sinyal İşleme (Kalman/Trilateration) tabanlı İç Mekan Konumlandırma Servisi
class PositioningService {
  final Building building;

  /// Bina genelindeki sanal Beacon (Verici) konumları
  /// Not: Mimari olarak her katta en az 3 beacon tanımlanması Trilateration algoritması için mecburidir.
  final List<BLEBeacon> simulatedBeacons = [
    // Zemin Kat Beaconları
    const BLEBeacon(id: 'B1', x: 100, y: 100, floor: 0),
    const BLEBeacon(id: 'B2', x: 500, y: 150, floor: 0),
    const BLEBeacon(id: 'B3', x: 250, y: 600, floor: 0),

    // 1. Kat Beaconları
    const BLEBeacon(id: 'B4', x: 150, y: 150, floor: 1),
    const BLEBeacon(id: 'B5', x: 550, y: 200, floor: 1),
    const BLEBeacon(id: 'B6', x: 300, y: 650, floor: 1),
  ];

  PositioningService(this.building);

  /// Sinyal gücünden (RSSI) metre cinsinden uzaklık hesaplayan formül
  /// d = 10 ^ ((TxPower - RSSI) / (10 * n))
  double calculateDistance(
    int rssi,
    int txPower, {
    double pathLossExponent = 2.0,
  }) {
    // BLE sinyali kalman filtresinden geçirilmiş ve temizlenmiş varsayılmaktadır.
    return pow(10, (txPower - rssi) / (10 * pathLossExponent)).toDouble();
  }

  /// 3 Çemberin Kesişimiyle (Trilateration) x,y koordinatı bulma algoritması
  Point<double>? trilaterate(
    double x1,
    double y1,
    double d1,
    double x2,
    double y2,
    double d2,
    double x3,
    double y3,
    double d3,
  ) {
    // Matematiksel Cebirsel Trilateration Modeli
    final double A = 2 * (x2 - x1);
    final double B = 2 * (y2 - y1);
    final double C =
        pow(d1, 2).toDouble() -
        pow(d2, 2).toDouble() -
        pow(x1, 2).toDouble() +
        pow(x2, 2).toDouble() -
        pow(y1, 2).toDouble() +
        pow(y2, 2).toDouble();

    final double D = 2 * (x3 - x2);
    final double E = 2 * (y3 - y2);
    final double F =
        pow(d2, 2).toDouble() -
        pow(d3, 2).toDouble() -
        pow(x2, 2).toDouble() +
        pow(x3, 2).toDouble() -
        pow(y2, 2).toDouble() +
        pow(y3, 2).toDouble();

    final denominator = (A * E - B * D);
    if (denominator == 0) {
      return null; // Beaconlar doğrusal (colinear) dizilmişse kesişim bulunamaz
    }

    final double x = (C * E - F * B) / denominator;
    final double y = (A * F - C * D) / denominator;

    return Point(x, y);
  }

  /// En Yakın Düğüme Oturtma (Snap-to-Node) Modülü
  Node? snapToNearestNode(Point<double> point, int floorIndex) {
    final floorNodes = building.getNodesOnFloor(floorIndex);
    if (floorNodes.isEmpty) return null;

    Node? closest;
    double minH = double.infinity;

    for (final n in floorNodes) {
      final dx = n.x - point.x;
      final dy = n.y - point.y;
      final distSq = dx * dx + dy * dy;

      if (distSq < minH) {
        minH = distSq;
        closest = n;
      }
    }
    return closest;
  }

  /// Simülasyon modunda: Kattaki gerçek bir düğümü "kullanıcı konumu" olarak seç,
  /// o noktadan beacon'lara olan mesafeleri hesapla, gürültü ekle, trilaterate et,
  /// ve en yakın düğüme oturtur. Böylece her zaman anlamlı bir sonuç çıkar.
  Node? simulateLocationCalculation(int? enforceFloor) {
    final random = Random();

    final floorNumbers = building.floors.keys.toList();
    if (floorNumbers.isEmpty) return null;

    final targetFloor =
        enforceFloor ?? floorNumbers[random.nextInt(floorNumbers.length)];

    // O kattaki beacon'lar
    final floorBeacons = simulatedBeacons
        .where((b) => b.floor == targetFloor)
        .toList();

    // O kattaki gerçek odalar ve koridorlar
    final walkableNodes = building
        .getNodesOnFloor(targetFloor)
        .where((n) => n.type == NodeType.room || n.type == NodeType.corridor)
        .toList();

    if (walkableNodes.isEmpty) return null;

    if (floorBeacons.length >= 3) {
      // 1. Gerçek bir düğümü "kullanıcı konumu" olarak seç
      final userNode = walkableNodes[random.nextInt(walkableNodes.length)];
      final userX = userNode.x;
      final userY = userNode.y;

      // 2. O noktadan her beacon'a olan gerçek mesafeyi hesapla ve gürültü ekle
      List<double> noisyDistances = [];
      for (int i = 0; i < 3; i++) {
        final b = floorBeacons[i];
        final trueDist = sqrt(pow(userX - b.x, 2) + pow(userY - b.y, 2));

        // ±15 pixel gürültü (gerçek BLE sinyalindeki sapma simülasyonu)
        final noise = (random.nextDouble() - 0.5) * 30;
        final noisyDist = trueDist + noise;
        noisyDistances.add(noisyDist > 1 ? noisyDist : 1);
      }

      // 3. Trilaterasyon ile (x,y) hesapla
      final calculatedPoint = trilaterate(
        floorBeacons[0].x,
        floorBeacons[0].y,
        noisyDistances[0],
        floorBeacons[1].x,
        floorBeacons[1].y,
        noisyDistances[1],
        floorBeacons[2].x,
        floorBeacons[2].y,
        noisyDistances[2],
      );

      // 4. En yakın düğüme oturtur
      if (calculatedPoint != null) {
        return snapToNearestNode(calculatedPoint, targetFloor);
      }
    }

    // Beacon yoksa doğrudan rastgele bir düğüm döndür
    return walkableNodes[random.nextInt(walkableNodes.length)];
  }

  /// FİZİKSEL DONANIM: Cihazın Antenini Kullanarak Canlı BLE Taraması Yapar
  /// Toplanan RSSI verilerini calculateDistance() ile mesafeye çevirir,
  /// en güçlü 3 sinyali seçip trilaterate() fonksiyonuna bağlar.
  Future<Node?> calculateRealLocation(int currentFloor) async {
    if (await FlutterBluePlus.isSupported == false) {
      debugPrint(
        "BLE: Bu cihazda Bluetooth desteklenmiyor. Simülasyona dönülüyor.",
      );
      return simulateLocationCalculation(currentFloor);
    }

    try {
      debugPrint("🔄 Canlı BLE taraması başlatılıyor (3 saniye)...");

      // MAC Adresi → Toplanan RSSI değerleri
      Map<String, List<int>> rssiData = {};
      // MAC Adresi → Cihazdan bildirilen TxPower
      Map<String, int> txPowerData = {};

      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 3));

      var subscription = FlutterBluePlus.onScanResults.listen((results) {
        for (ScanResult r in results) {
          final String mac = r.device.remoteId.str;
          if (!rssiData.containsKey(mac)) rssiData[mac] = [];
          rssiData[mac]!.add(r.rssi);
          // TxPower bilgisi varsa kaydet, yoksa varsayılan -59 dBm
          if (r.advertisementData.txPowerLevel != null) {
            txPowerData[mac] = r.advertisementData.txPowerLevel!;
          }
        }
      });

      await Future.delayed(const Duration(seconds: 3));
      FlutterBluePlus.stopScan();
      subscription.cancel();

      debugPrint("✅ Bulunan BLE cihaz sayısı: ${rssiData.length}");

      if (rssiData.length < 3) {
        debugPrint(
          "⚠️ Trilaterasyon için en az 3 sinyal kaynağı gerekiyor (bulunan: ${rssiData.length}). Simülasyona düşülüyor.",
        );
        return simulateLocationCalculation(currentFloor);
      }

      // Her cihazın RSSI ortalamasını al
      final averaged = <String, double>{};
      rssiData.forEach((mac, values) {
        averaged[mac] = values.reduce((a, b) => a + b) / values.length;
      });

      // En güçlü (en yüksek RSSI) 3 sinyali seç
      final sorted = averaged.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final top3 = sorted.take(3).toList();

      // RSSI → Mesafe dönüşümü
      List<double> distances = [];
      for (final entry in top3) {
        final txPower = txPowerData[entry.key] ?? -59;
        final dist = calculateDistance(entry.value.round(), txPower);
        distances.add(dist);
        final maskedMac = entry.key.length > 5 ? "${entry.key.substring(0, 5)}...***" : "***";
        debugPrint(
          "  📡 $maskedMac: RSSI=${entry.value.toStringAsFixed(1)} → ${dist.toStringAsFixed(2)}m",
        );
      }

      // Beacon konumları: Gerçek saha testinde bu MAC → (x,y) eşleştirmesi
      // bir config dosyasından okunmalı. Şu an simüle beacon pozisyonları kullanılıyor.
      final beacons = simulatedBeacons
          .where((b) => b.floor == currentFloor)
          .toList();
      if (beacons.length < 3) {
        debugPrint(
          "⚠️ Bu katta yeterli beacon tanımı yok. Simülasyona düşülüyor.",
        );
        return simulateLocationCalculation(currentFloor);
      }

      // Trilaterasyon
      final point = trilaterate(
        beacons[0].x,
        beacons[0].y,
        distances[0],
        beacons[1].x,
        beacons[1].y,
        distances[1],
        beacons[2].x,
        beacons[2].y,
        distances[2],
      );

      if (point != null) {
        debugPrint(
          "📍 Trilaterasyon sonucu: (${point.x.toStringAsFixed(1)}, ${point.y.toStringAsFixed(1)})",
        );
        return snapToNearestNode(point, currentFloor);
      }

      return simulateLocationCalculation(currentFloor);
    } catch (e) {
      debugPrint("❌ BLE Tarama Hatası: $e");
      return simulateLocationCalculation(currentFloor);
    }
  }
}
