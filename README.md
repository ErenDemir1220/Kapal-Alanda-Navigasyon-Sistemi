# Afet Durumlarında Konuma Dayalı Acil Çıkış Yönlendirme Sistemi (TÜBİTAK 2209-A)

Bu proje; TÜBİTAK 2209-A Üniversitesi Öğrencileri Araştırma Projeleri Destekleme Programı kapsamında, Biruni Üniversitesi bünyesinde geliştirilmiş akademik ve uygulamalı bir araştırmadır.

---

## 👨‍🏫 Proje Künyesi

- **Destekleyen Program**: TÜBİTAK 2209-A Üniversitesi Öğrencileri Araştırma Projeleri
- **Üniversite**: Biruni Üniversitesi
- **Danışman**: Arş. Gör. Hazal Nur Marim Akpınar
- **Geliştirici**: Eren Demir

---

## 🎯 Projenin Amacı ve Önemi

Büyük ve karmaşık binalarda (üniversite kampüsleri, hastaneler, alışveriş merkezleri, havalimanları vb.) yangın, deprem veya acil durumlarda tahliye süreçleri hayati önem taşır:
- Standart acil çıkış yönlendirme tabelaları duman, panik veya yetersiz görüş nedeniyle gözden kaçabilir.
- Kullanıcılar binanın düzenine yabancı olduğunda yanlış veya kapalı çıkışlara yönelebilir.
- Çıkış rotası hesaplanırken katlar arası merdiven geçişlerinin ve en yakın çıkış kapısının anlık olarak belirlenmesi gerekir.

**Afet Durumlarında Konuma Dayalı Acil Çıkış Yönlendirme Sistemi**, kullanıcının bulunduğu katı ve konumu tespit ederek, çok katlı graph (çizge) teorisi ve Dijkstra algoritması ile en kısa ve güvenli acil çıkış yolunu Flutter tabanlı mobil arayüzde dinamik olarak çizer.

---

## 🌟 Ana Bileşenler ve Özellikler

### 1. Flutter Mobil Navigasyon Uygulaması (`acil_cikis_app/`)
- **Çok Katlı Yol Bulma Algoritması (`pathfinding_service.dart`)**:
  - Binadaki koridorlar, odalar ve çıkış kapıları düğüm (node), aralarındaki yollar ise kenar (edge) olarak modellenir.
  - Merdiven geçişleri katlar arası özel dikey kenarlarla (`stair_connections.json`) bağlanır.
  - Dijkstra algoritması ile kullanıcının konumundan en yakın acil çıkış kapısına olan optimum rota milisaniyeler seviyesinde hesaplanır.
- **CustomPainter Görselleştirme (`floor_plan_painter.dart`)**:
  - Kat krokileri üzerinde kullanıcının anlık konumu, merdiven geçiş noktaları, acil çıkış kapıları ve çizilen yeşil/kırmızı yönlendirme rotası yüksek performansla işlenir.
- **Modüler Yapı**:
  - `models/`: `building.dart`, `floor.dart`, `node.dart`, `edge.dart`
  - `screens/`: `home_screen.dart`, `floor_plan_screen.dart`, `analytics_screen.dart`
  - `services/`: `pathfinding_service.dart`, `positioning_service.dart`, `sync_service.dart`, `data_service.dart`

### 2. Web Tabanlı İnteraktif Kalibrasyon Araçları (`araclar/`)
Bina mimari planlarını mobil uygulamada kullanılabilir hale getirmek için geliştirilmiş HTML5 Canvas tabanlı web araçları:
- `kalibrasyon.html`: Kat kroki görseli üzerinde düğüm (node) noktalarını sürükle-bırak yöntemiyle işaretleme, koordinatlandırma ve kalibre etme aracı.
- `kroki_isaretleme_araci.html`: Koridor ve çıkış yollarını düğümler arası kenarlar olarak bağlama aracı.
- `merdiven_baglanti_araci.html`: Zemin kat ile 1. kat arasındaki merdiven geçiş noktalarını eşleştirme aracı.
- Araçlardan dışa aktarılan JSON dosyaları (`zemin_kat.json`, `kat_1.json`, `stair_connections.json`) uygulamanın veri tabanını oluşturur.

### 3. Akademik Raporlama ve Dokümantasyon
- `SONUC_RAPORU.tex`: TÜBİTAK 2209-A standartlarına uygun olarak hazırlanmış LaTeX formatlı akademik sonuç raporu.
- `SONUC_RAPORU.md`: Raporun tam metin Markdown versiyonu.
- `dokuman/`: İlgili teknik yazılar, kroki çizim görselleri ve belge içerikleri.

---

## 🏗️ Sistem Mimarisi

```text
[ HTML5 Canvas Kalibrasyon Araçları (araclar/) ]
                │
                │ (Kat Krokisi İşaretleme & Export)
                ▼
  [ JSON Çizge Veri Deposu (assets/data/) ]
   ├── zemin_kat.json
   ├── kat_1.json
   └── stair_connections.json
                │
                ▼
   [ Flutter Mobil Uygulaması (acil_cikis_app/) ]
                │
                ├──> [ PathfindingService ] ──> Dijkstra Çok Katlı Rota Hesabı
                ├──> [ PositioningService ]  ──> Konum & Kat Tespiti
                └──> [ FloorPlanPainter ]    ──> CustomPainter Kat Rota Çizimi
```

---

## 📁 Detaylı Proje Yapısı

```text
Tubitak Projesi/
├── acil_cikis_app/                      # Flutter Mobil Uygulaması
│   ├── lib/
│   │   ├── main.dart                    # Uygulama başlangıç noktası
│   │   ├── models/                      # Building, Floor, Node, Edge veri modelleri
│   │   ├── screens/                     # Ana ekran, kat planı ve analiz ekranları
│   │   ├── services/                    # Dijkstra yol bulma, konum ve senkronizasyon servisleri
│   │   ├── utils/                       # Renkler ve stil sabitleri
│   │   └── widgets/                     # CustomPainter harita çizim bileşeni
│   ├── assets/
│   │   ├── data/                        # Kat düğüm ve merdiven JSON dosyaları
│   │   └── images/                      # Kat harita görsel krokileri
│   ├── test/                            # Yol bulma ve çizge entegrasyon testleri
│   └── pubspec.yaml
├── araclar/                             # Web tabanlı harita kalibrasyon araçları
│   ├── kalibrasyon.html                 # Kat düğüm noktaları kalibrasyon sayfası
│   ├── kroki_isaretleme_araci.html       # Kroki yol işaretleme aracı
│   └── merdiven_baglanti_araci.html     # Katlar arası merdiven bağlama aracı
├── kat_planlari/                        # Orijinal mimari kat görselleri
├── dokuman/                             # Proje metin içerikleri ve sunum belgeleri
├── SONUC_RAPORU.tex                     # Akademik LaTeX TÜBİTAK Sonuç Raporu
├── SONUC_RAPORU.md                      # Akademik Markdown TÜBİTAK Sonuç Raporu
└── README.md
```

---

## 🚀 Kurulum ve Çalıştırma Rehberi

### 1. Mobil Uygulamayı Çalıştırma (Flutter)

```bash
# Flutter uygulamasının bulunduğu klasöre gidin
cd acil_cikis_app

# Bağımlılıkları çekin
flutter pub get

# Bağlı cihazda veya emülatörde çalıştırın
flutter run
```

### 2. Kalibrasyon Araçlarını Kullanma

1. `araclar/kalibrasyon.html` dosyasını tarayıcınızda (Chrome, Edge vb.) açın.
2. Mimari kroki görselini yükleyin ve düğüm noktalarını sürükleyerek koridor/çıkışlara yerleştirin.
3. **"📦 Tüm Katları Export Et"** butonuna basarak JSON dosyalarını bilgisayarınıza indirin.
4. İndirilen JSON dosyalarını `acil_cikis_app/assets/data/` klasörüne kopyalayarak harita verisini güncelleyin.

---

## 📄 Lisans

Bu proje akademik araştırma ve lisans projesi olarak hazırlanmıştır. **MIT** Lisansı altında açık kaynak olarak sunulmaktadır.
