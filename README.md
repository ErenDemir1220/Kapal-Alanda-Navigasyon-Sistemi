# Afet Durumlarında Konuma Dayalı Acil Çıkış Yönlendirme Sistemi (TÜBİTAK 2209-A)

Bu proje, Biruni Üniversitesi bünyesinde TÜBİTAK 2209-A Lisans Araştırma Projeleri Destekleme Programı kapsamında geliştirilmiştir.

- **Danışman**: Arş. Gör. Hazal Nur Marim Akpınar
- **Geliştirici**: Eren Demir

## Proje Hakkında

Karmaşık binalarda veya yangın/deprem gibi afet durumlarında kullanıcıların bulundukları konuma göre en kısa ve güvenli acil çıkış rotasını hesaplayan çok katlı iç mekân (indoor) navigasyon sistemidir.

## Bileşenler

### 1. Flutter Mobil Uygulaması (`acil_cikis_app/`)
- **Dijkstra Algoritması**: Katlar, koridorlar ve merdivenler arası çok katlı yol bulma algoritması (`pathfinding_service.dart`).
- **CustomPainter Çizim**: Kat planları üzerinde canlı düğüm, merdiven ve rota çizimi (`floor_plan_painter.dart`).
- **Kat & Bina Modelleri**: `building.dart`, `floor.dart`, `node.dart`, `edge.dart`.

### 2. Kalibrasyon ve İşaretleme Araçları (`araclar/`)
- `kalibrasyon.html`: Kat krokisi üzerine düğüm (node) noktalarını sürükleyerek yerleştirme ve kalibre etme aracı.
- `merdiven_baglanti_araci.html`: Katlar arası merdiven geçişlerini tanımlama aracı.
- Araçlar üzerinden üretilen JSON verileri `acil_cikis_app/assets/data/` klasörüne aktarılarak harita veritabanını oluşturur.

### 3. Raporlama ve Dokümanlar (`SONUC_RAPORU`)
- `SONUC_RAPORU.tex`: Projenin akademik sonuç raporu (LaTeX formatı).
- `SONUC_RAPORU.md`: Raporun Markdown kopyası.

## Proje Yapısı

```
Tubitak Projesi/
├── acil_cikis_app/          # Flutter mobil uygulama
│   ├── lib/                 # Dart kaynak kodları (models, screens, services, widgets)
│   ├── assets/data/         # Kat planı düğüm ve merdiven JSON verileri
│   └── assets/images/       # Kat harita krokileri
├── araclar/                 # Web tabanlı harita kalibrasyon araçları
├── kat_planlari/            # Orijinal mimari kat görselleri
├── SONUC_RAPORU.tex         # TÜBİTAK LaTeX sonuç raporu
└── SONUC_RAPORU.md          # TÜBİTAK Markdown sonuç raporu
```

## Çalıştırma

### Mobil Uygulama

```bash
cd acil_cikis_app
flutter pub get
flutter run
```

### Kalibrasyon Aracını Kullanma

`araclar/kalibrasyon.html` dosyasını tarayıcıda açıp kat kroki görselini yükleyebilir, noktaları kalibre edip "Tüm Katları Export Et" butonu ile JSON verilerini indirebilirsiniz.
