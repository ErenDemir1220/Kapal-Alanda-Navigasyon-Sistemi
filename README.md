# 🏢 Afet Durumlarında Konuma Dayalı Acil Çıkış Yönlendirme Sistemi

**TÜBİTAK 2209-A** | Biruni Üniversitesi  
**Danışman:** Arş. Gör. Hazal Nur Marim Akpınar

## 📂 Proje Yapısı

```
Tubitak Projesi/
├── acil_cikis_app/          ← Flutter mobil uygulama
│   ├── lib/                 ← Dart kaynak kodu
│   ├── assets/data/         ← Bina verileri (JSON)
│   ├── assets/images/       ← Kat planı görselleri
│   └── test/                ← Unit testler
├── araclar/                 ← Geliştirme araçları
│   ├── kalibrasyon.html     ← Node kalibrasyon aracı
│   ├── kroki_isaretleme_araci.html
│   └── merdiven_baglanti_araci.html
├── dokuman/                 ← Proje belgeleri
├── kat_planlari/            ← Orijinal kat planı görselleri
└── yedekler/                ← Eski dosya yedekleri
```

## 🚀 Çalıştırma

```bash
cd acil_cikis_app
flutter pub get
flutter run
```

## 🔧 Kalibrasyon Aracı Kullanımı

1. `araclar/kalibrasyon.html` dosyasını tarayıcıda açın
2. Kat planı üzerinde noktaları sürükleyerek kalibre edin
3. **"📦 Tüm Katları Export Et"** ile JSON dosyalarını kaydedin
4. Kaydedilen dosyaları `acil_cikis_app/assets/data/` klasörüne kopyalayın
5. Flutter uygulamasını yeniden çalıştırın

## 📋 Teknolojiler

- **Flutter** (Dart) — Mobil uygulama
- **Dijkstra algoritması** — Çok katlı yol bulma
- **CustomPainter** — Kat planı görselleştirme
- **HTML/Canvas** — Geliştirme araçları
