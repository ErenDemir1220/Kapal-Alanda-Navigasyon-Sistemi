import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

/// Uzak veri tabanından (REST/Bulut) kat planlarını indirme servisi (Proje Hedefi 4)
/// Offline-First mimarisi ile kurulmuştur. Eğer uzak sunucuya bağlanılamazsa
/// sistem çökmek yerine cihaz içerisindeki lokal '.json' verilerine döner.
class SyncService {
  // TODO: GitHub reposu açıldığında gerçek URL'ler buraya yazılacak.
  // Şu an repo henüz oluşturulmadığı için bu adresler çalışmaz, sistem otomatik olarak
  // cihaz içindeki yerel JSON dosyalarına (Offline-First fallback) düşer.
  static const String remoteZeminKatUrl =
      'https://raw.githubusercontent.com/tubitak/maps/main/zemin_kat.json';
  static const String remoteKat1Url =
      'https://raw.githubusercontent.com/tubitak/maps/main/kat_1.json';
  static const String remoteBaglantiUrl =
      'https://raw.githubusercontent.com/tubitak/maps/main/merdiven_baglantilari.json';

  /// Veri tabanından (Cloud) JSON dosyasını asenkron olarak çekmeyi dener.
  /// Eğer başarısız olursa null döner ve sistem Local (Cihaz İçi) kopyaya düşer.
  static Future<Map<String, dynamic>?> fetchCloudData(
    String endpointUrl,
  ) async {
    try {
      debugPrint(
        '☁️ [SyncService] Bulut veritabanına bağlanılıyor: $endpointUrl',
      );
      final response = await http
          .get(Uri.parse(endpointUrl))
          .timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        debugPrint('✅ [SyncService] Veri başarıyla indirildi: $endpointUrl');
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        debugPrint(
          '❌ [SyncService] Sunucu hatası (Status: ${response.statusCode}) - API erişimi reddedildi.',
        );
        return null;
      }
    } catch (e) {
      debugPrint(
        '⚠️ [SyncService] İnternet bağlantısı yok veya sunucu yanıt vermiyor. Offline moda (Local Veriye) geçiliyor.',
      );
      return null;
    }
  }
}
