# 🏢 Afet Durumlarında Konuma Dayalı Acil Çıkış Yönlendirme Sistemi (TÜBİTAK 2209-A)

![Flutter](https://img.shields.io/badge/Flutter-3.0%2B-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.0-0175C2?logo=dart&logoColor=white)
![TÜBİTAK 2209-A](https://img.shields.io/badge/T%C3%9CB%C4%B0TAK-2209--A-red)
![Biruni Üniversitesi](https://img.shields.io/badge/Biruni-%C3%9Cniversitesi-navy)
![License](https://img.shields.io/badge/License-MIT-purple)

> **TÜBİTAK 2209-A Üniversitesi Öğrencileri Araştırma Projesi** kapsamında Biruni Üniversitesi bünyesinde geliştirilen bu proje; afet durumlarında veya karmaşık bina yapılarında kullanıcıların bulundukları konuma göre en kısa ve güvenli acil çıkış rotasını çok katlı harita üzerinde dinamik olarak çizen mobil karar destek ve navigasyon sistemidir.

---

## 👨‍🏫 Proje Künyesi

- **Destekleyen Kurum**: TÜBİTAK (2209-A Programı)
- **Üniversite**: Biruni Üniversitesi
- **Danışman**: Arş. Gör. Hazal Nur Marim Akpınar
- **Geliştirici**: Eren Demir

---

## 🌟 Öne Çıkan Özellikler

- 🚨 **Afet Anı Acil Çıkış Yönlendirmesi**: Yangın, deprem veya acil durumlarda en yakın güvenli çıkış kapısını tespit eder.
- 🧮 **Çok Katlı Dijkstra Rota Algoritması**: Katlar, koridorlar ve merdiven geçişlerini içeren çizge (graph) veri yapısı üzerinde en kısa ve engelsiz yolu milisaniyeler içinde hesaplar.
- 🎨 **Flutter CustomPainter Kat Planı Görselleştirme**: Kat krokileri üzerinde kullanıcı konumunu, merdiven geçişlerini ve acil çıkış rotasını yüksek performansla çizer.
- 📐 **HTML5 Canvas İnteraktif Kalibrasyon Araçları**: Bina krokilerini web tarayıcısı üzerinden sürükle-bırak noktalarla işaretleme, kalibre etme ve merdiven bağlantılarını JSON olarak dışa aktarma araçları.
- 📄 **Akademik Dokümantasyon & LaTeX Raporu**: Projenin tüm teorik, metodolojik ve deneysel sonuçlarını içeren tam kapsamlı sonuç raporu (`SONUC_RAPORU.tex`).

---

## 🏗️ Sistem Mimarisi ve Çalışma Akışı

```text
[ İnteraktif HTML5 Kalibrasyon Aracı ]
                 │ (Kat krokisi üzerinde düğüm & merdiven haritalama)
                 ▼
     [ JSON Bina Veri Tabanı ] (Zemin Kat, 1. Kat, Merdiven Bağlantıları)
                 │
                 ▼
      [ Flutter Mobil Uygulaması ]
                 │
                 ├──> [ Pathfinding Service ] (Dijkstra Algoritması)
                 ├──> [ Positioning Service ] (Konum & Kat Tespiti)
                 └──> [ FloorPlanPainter ]    (CustomPainter Rota Çizimi)
```

---

## 🛠️ Teknoloji Yığını

| Bileşen | Teknoloji |
|---|---|
| **Mobil Uygulama** | Flutter (Dart), `CustomPainter`, `provider` |
| **Algoritma** | Yönlü/Yönsüz Çizge Teorisi, Dijkstra En Kısa Yol Algoritması |
| **Geliştirme Araçları** | HTML5 Canvas, JavaScript, CSS3 (Kalibrasyon & Haritalama) |
| **Akademik Raporlama** | LaTeX, TeX Live, Markdown |

---

## 🚀 Kurulum ve Çalıştırma

### 1. Mobil Uygulamayı Çalıştırma (Flutter)

```bash
# Mobil uygulama klasörüne gidin
cd acil_cikis_app

# Bağımlılıkları yükleyin
flutter pub get

# Uygulamayı cihazda veya emülatörde çalıştırın
flutter run
```

### 2. Kat Kalibrasyon ve İşaretleme Araçlarını Kullanma

1. `araclar/kalibrasyon.html` dosyasını herhangi bir web tarayıcısında açın.
2. Kat planı görselini yükleyin ve düğüm (node) noktalarını sürükleyerek yerleştirin.
3. Merdiven ve geçiş bağlantılarını tanımlayın.
4. **"📦 Tüm Katları Export Et"** butonuna basarak oluşturulan JSON dosyalarını indirin.
5. İndirilen JSON verilerini `acil_cikis_app/assets/data/` klasörüne kopyalayın.

---

## 📁 Proje Klasör Yapısı

```text
Tubitak Projesi/
├── acil_cikis_app/          # Flutter mobil uygulama kaynak kodları
│   ├── lib/                 # Dart kaynak kodu (screens, models, services, widgets)
│   ├── assets/data/         # Kat planı düğüm ve merdiven verileri (JSON)
│   ├── assets/images/       # Kat planı görselleri
│   └── test/                # Yol bulma ve bağlantı unit testleri
├── araclar/                 # Web tabanlı kat kalibrasyon ve çizge işaretleme araçları
│   ├── kalibrasyon.html     # Kat planı düğüm kalibrasyon aracı
│   ├── kroki_isaretleme_araci.html
│   └── merdiven_baglanti_araci.html
├── dokuman/                 # Proje belgeleri, içerik metinleri ve CV
├── kat_planlari/            # Orijinal mimari kat planı görselleri
├── SONUC_RAPORU.md          # Markdown formatlı proje sonuç raporu
└── SONUC_RAPORU.tex         # LaTeX formatlı akademik TÜBİTAK sonuç raporu
```

---

## 📄 Lisans

Bu proje akademik araştırma ve geliştirme amacıyla hazırlamıştır. **MIT** lisansı altındadır.
