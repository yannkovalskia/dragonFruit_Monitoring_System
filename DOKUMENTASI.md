# Dokumentasi Project Smart Dragon Fruit Monitoring

## 1. Latar Belakang

Budidaya buah naga dipengaruhi oleh kondisi lingkungan, seperti suhu dan kelembapan udara, intensitas cahaya, serta kelembapan tanah. Pemantauan manual membutuhkan waktu dan tidak selalu memberikan informasi terbaru.

Project **Smart Dragon Fruit Monitoring** dirancang untuk membaca kondisi lingkungan menggunakan sensor yang terhubung ke ESP32, mengirimkan data melalui Firebase, lalu menampilkannya pada aplikasi Flutter. Dengan demikian, pengguna dapat memantau kondisi tanaman melalui satu dashboard.

## 2. Tujuan

- Memantau kondisi lingkungan di area budidaya buah naga.
- Menampilkan data sensor melalui aplikasi secara berkala.
- Menyediakan informasi status koneksi dan waktu pembaruan data.
- Menampilkan tren pembacaan sensor secara visual dan interaktif.
- Menjadi dasar pengembangan sistem pemantauan yang dapat dilengkapi sensor dan fitur kontrol di kemudian hari.

## 3. Perangkat Keras

Perangkat keras yang digunakan atau direncanakan dalam sistem:

| Perangkat | Fungsi |
|---|---|
| ESP32 | Membaca sensor dan mengirimkan data ke Firebase melalui Wi-Fi. |
| LDR sensor | Mendeteksi kondisi atau intensitas cahaya (Digital: 0 = Terang, 1 = Gelap). |
| DHT22 | Mengukur suhu (°C) dan kelembapan udara (%). |
| Infrared sensor | Mendeteksi keberadaan objek (Digital: 0 = Terdeteksi, 1 = Bebas). |
| Soil moisture sensor | Membaca kelembapan tanah (Nilai ADC). |
| OLED I2C display | Menampilkan informasi sensor secara lokal pada perangkat. |

> Implementasi firmware ESP32 dan koneksi OLED tidak tersedia di repository aplikasi ini. Tabel di atas merangkum perangkat sesuai informasi project.

## 4. Fitur yang Sudah Tersedia

### Aplikasi Flutter

- **Inisialisasi & Keamanan**:
  - Inisialisasi Firebase saat aplikasi dijalankan.
  - Autentikasi Firebase secara anonim (`signInAnonymously`).
- **Integrasi Firebase Realtime**:
  - Membaca data realtime dari Firebase Realtime Database pada path `monitoring`.
  - Satu stream terpusat (`MonitoringService`) yang digunakan bersama oleh Dashboard dan Trends untuk efisiensi koneksi.
- **Halaman Monitoring (Dashboard)**:
  - Header koneksi, status sinkronisasi, dan waktu pembaruan terakhir.
  - Kartu status ringkasan kondisi lingkungan (Optimal / Perlu perhatian).
  - Kartu metrik individual untuk Suhu Udara, Kelembapan Udara, Intensitas Cahaya (LDR), dan Kelembapan Tanah (ADC).
  - Bagian status sensor IR dengan indikasi deteksi objek.
  - Alert aktif untuk suhu di atas 35°C, kelembapan udara di bawah 40% atau di atas 85%, dan soil moisture kering pada ADC >= 2800. Soil moisture kembali normal pada ADC <= 2000.
  - Notifikasi lokal saat aplikasi aktif menerima pembaruan Firebase; kondisi abnormal bersamaan digabung dan notifikasi tidak diulang sampai kondisi normal lalu abnormal kembali.
- **Halaman Deteksi IR**:
  - Halaman khusus untuk pemantauan fokus deteksi objek sensor infrared.
- **Halaman Trends (Grafik Riwayat Sensor)**:
  - **Grafik Garis Kustom (`SensorTrendChart`)**: Dibangun menggunakan `CustomPainter` bawaan Flutter tanpa dependensi eksternal, lengkap dengan sumbu X (timestamp waktu lokal `HH:mm:ss`), sumbu Y (skala nilai sensor), garis kisi (*gridlines*), dan *gradient fill*.
  - **Visualisasi Sesuai Jenis Sensor**:
    - *Sensor Analog* (Suhu, Kelembapan Udara, Kelembapan Tanah): Digambarkan dengan kurva halus (*bezier curve*).
    - *Sensor Digital* (LDR dan IR): Digambarkan dengan garis undak (*step-line*) tegas dengan penanda status digital yang jelas (0 dan 1).
  - **Pilihan Sensor Terpisah (*Filter Chips*)**: Pengguna dapat berpindah antar sensor secara terpisah (Suhu Udara, Kelembapan Udara, Kelembapan Tanah, Intensitas Cahaya LDR, dan Sensor IR).
  - **Interaksi Sentuh (*Touch Inspection*)**: Menyentuh titik grafik memunculkan garis pandu vertikal dan tooltip detail waktu serta nilai sensor.
  - **Statistik Sesi Realtime**: Menampilkan nilai terkini, rata-rata sesi, nilai minimum, nilai maksimum, rentang waktu grafik, dan jumlah titik sampel yang terkumpul.
  - **Buffer Memori Terkelola**: Mengelola riwayat sesi hingga 60 titik sampel (*FIFO bounded buffer*) dengan logika pencegahan duplikasi sampel saat nilai tidak berubah.
  - **Informative Empty State**: Menyajikan tampilan state kosong yang ramah dan transparan saat data belum cukup (< 2 titik data), tanpa memalsukan data.

### Fitur yang Belum Selesai

- Halaman **Settings** masih berupa placeholder; pengaturan konfigurasi perangkat belum tersedia.

## 5. Rencana Fitur yang Akan Ditambahkan

### Perangkat Keras

- **Sensor gas MQ-2** untuk membaca indikasi gas atau asap di sekitar area pemantauan.
- **Sensor pH tanah** untuk mengukur tingkat keasaman tanah.

### Aplikasi

- Dashboard pembacaan sensor pH tanah dan gas MQ-2.
- Penyimpanan riwayat log jangka panjang di sisi server/database (misalnya pencatatan periodik dengan timestamp ke path khusus `history` atau Firestore) agar tren antar-hari/minggu dapat tersimpan permanen.

## 6. Alur Koneksi Sistem

```text
Sensor (DHT22, LDR, Soil Moisture, IR)
  │
  ▼
ESP32 membaca data sensor
  │
  │ Wi-Fi / Internet
  ▼
Firebase Realtime Database (path: "monitoring")
  │
  │ Stream realtime (onValue)
  ▼
MonitoringService (Flutter)
  │
  ├──────────────────────────┐
  ▼                          ▼
Dashboard Monitoring       Halaman Trends
(Data Terkini & Status)    (Grafik Sesi & Statistik)
```

ESP32 membaca nilai sensor lalu memperbarui objek data pada node `monitoring` di Firebase. Aplikasi Flutter berlangganan perubahan data melalui `MonitoringService.monitoringStream`. Setiap event pembaruan dialirkan ke Dashboard untuk pembaruan kartu instan, dan ke modul Trends untuk dihimpun ke dalam buffer riwayat sesi monitoring aktif.

## 7. Struktur Kode & Modul Terkait Halaman Trends

Berikut modul baru dan pembaruan arsitektur yang diterapkan:

| File / Modul | Deskripsi |
|---|---|
| `lib/models/sensor_reading.dart` | Model data `SensorReading` dengan timestamp waktu penerimaan lokal, enum `SensorType` (konfigurasi warna, unit, batas normal, digital/analog), metode perbandingan `hasSameValues`, dan kelas kalkulasi `SensorStatistics`. |
| `lib/models/sensor_alert.dart` | Threshold sementara sensor, state tracking alert aktif, dan hysteresis soil moisture. |
| `lib/services/local_notification_service.dart` | Inisialisasi notifikasi lokal dan permintaan izin Android/iOS. |
| `lib/widgets/sensor_trend_chart.dart` | Komponen visual grafik interaktif menggunakan `CustomPainter`, mendukung kurva analog, garis undak digital, gridlines, penanda titik, dan gesture sentuh/geser. |
| `lib/screens/trends_page.dart` | Layar Trends lengkap dengan header status stream, chip filter sensor horizontal (*wrap* responsif), grafik tren, kartu statistik metrik, dan kartu transparansi batasan data Firebase. |
| `lib/screens/monitoring_page.dart` | Mengintegrasikan `TrendsPage` ke dalam Tab `Trends`, mengelola in-memory list `_history` (maksimal 60 sampel) dengan debounce pencegahan duplikasi data, membagikan stream dengan Dashboard, dan memproses alert dari stream yang sama. |

## 8. Batasan Sistem Saat Ini

1. **Penyimpanan Riwayat di Firebase**:
   Path `monitoring` di Firebase Realtime Database saat ini hanya menyimpan satu objek snapshot nilai sensor terkini (ditimpa setiap ESP32 mengirim data). Database belum memiliki tabel atau log riwayat waktu lampau (*historical log*), sehingga grafik tren pada aplikasi dihimpun secara dinamis dari stream realtime selama aplikasi aktif dibuka.
2. **Ketiadaan Aktuator**:
   Sistem saat ini berfokus pada pemantauan (*monitoring*) dan penyajian informasi, belum memiliki aktuator untuk tindakan otomatis (seperti pompa air otomatis atau kipas pendingin).
3. **Format Data Mentah**:
   Sensor kelembapan tanah masih mengirimkan nilai analog mentah (ADC), belum dikalibrasi menjadi persentase kelembapan tanah volumetrik.
4. **Notifikasi Saat Aplikasi Aktif**:
   Pemeriksaan threshold dan notifikasi lokal berjalan saat aplikasi aktif menerima stream Firebase. Notifikasi ketika aplikasi berada di background atau ditutup belum diimplementasikan. Threshold pada implementasi ini bersifat sementara untuk pengujian dan perlu divalidasi sebelum digunakan sebagai standar agrikultur.

## 9. Struktur Data Firebase

Aplikasi membaca data dari path:

```text
monitoring
```

Field yang digunakan oleh aplikasi:

| Field | Tipe Data | Keterangan |
|---|---|---|
| `suhu` | `number` | Suhu udara dalam derajat Celsius (°C) dari sensor DHT22. |
| `kelembapanUdara` | `number` | Kelembapan udara dalam persen (%) dari sensor DHT22. |
| `soilMoisture` | `number` | Pembacaan analog mentah (ADC) kelembapan tanah. |
| `ldr` | `number` | Status digital cahaya LDR (0: Terang, 1: Gelap). |
| `ir` | `number` | Status digital sensor infrared (0: Objek Terdeteksi, 1: Bebas). |

## 10. Kesimpulan

Smart Dragon Fruit Monitoring telah berhasil mengintegrasikan pemantauan kondisi lingkungan budidaya buah naga melalui ESP32, Firebase Realtime Database, dan aplikasi Flutter. Penambahan halaman **Trends** melengkapi aplikasi dengan analisis visual tren sensor secara realtime, statistik sesi komprehensif, dan visualisasi yang adaptif baik untuk sensor analog maupun sensor digital, dengan tetap menjaga integritas arsitektur dan efisiensi memori.
