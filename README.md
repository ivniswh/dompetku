# Dompetku — Dashboard Keuangan Pribadi (Flutter + Google Sheets)

Aplikasi Android native (Flutter) dengan Light/Dark Mode (tersimpan di SharedPreferences),
tema Emerald Green + Champagne Gold, backend Google Sheets lewat Google Apps Script.

## Struktur
```
dompetku/
├─ pubspec.yaml
├─ setup.sh                  # membuat folder android/, izin INTERNET, flutter pub get
├─ backend/
│  ├─ Code.gs                # doGet + doPost + setup() untuk Google Apps Script
│  └─ appsscript.json
└─ lib/
   ├─ main.dart
   ├─ theme/app_theme.dart           # Palette light/dark, gradient emerald
   ├─ utils/format.dart              # Rupiah, tanggal, kalkulator, formatter input
   ├─ models/models.dart             # Wallet, TxItem, DebtItem, BudgetInfo, DashboardData
   ├─ services/api_service.dart      # HTTP ke Apps Script (GET + POST dengan redirect 302)
   ├─ state/app_state.dart           # Provider: cache lokal, antrean offline, tema, pengaturan
   ├─ widgets/{glass_card,common,tx_tile}.dart
   └─ screens/{home_shell,dashboard_screen,input_sheet,transaksi_screen,analisis_screen,profil_screen}.dart
```

## A. Siapkan Google Sheets + Apps Script
1. Buat Google Sheet baru → **Extensions → Apps Script**.
2. Tempel isi `backend/Code.gs`. Di *Project Settings* aktifkan "Show appsscript.json" dan pastikan `timeZone` = `Asia/Jakarta` (lihat `backend/appsscript.json`).
3. Pilih fungsi **`setup`** → **Run** (izinkan akses). Otomatis dibuat 4 tab beserta rumus:
   `Transaksi`, `Dompet`, `Budget`, `Hutang_Piutang`.
4. Ubah `saldo_awal` di tab **Dompet** sesuai saldo nyata (default: Cash 250.000, BCA 9.100.000, BRI 5.500.000 = Rp 14.850.000).
5. **Deploy → New deployment → Web app** → Execute as: *Me*, Who has access: *Anyone* → salin URL `.../exec`.
   Setelah mengubah kode: *Manage deployments → Edit → New version*.

### Aturan data
| Tipe di `Transaksi` | Efek saldo akun `sumber_dana` | Catatan |
|---|---|---|
| `Pengeluaran` | keluar | dihitung ke Budget & grafik harian |
| `Tip` | masuk | Pemasukan Tip (di luar gaji) |
| `Hutang` | masuk | kamu meminjam dari teman → juga tercatat di `Hutang_Piutang` (*Hutang Ke Teman*) |
| `Piutang` | keluar | kamu meminjamkan ke teman → tercatat di `Hutang_Piutang` (*Teman Hutang*) |

### Rumus di Google Sheets
**Dompet** (baris 2–4, akun di kolom A):
- `total_masuk` (C): `=SUMIFS(Transaksi!$E:$E,Transaksi!$F:$F,$A2,Transaksi!$C:$C,"Tip")+SUMIFS(Transaksi!$E:$E,Transaksi!$F:$F,$A2,Transaksi!$C:$C,"Hutang")`
- `total_keluar` (D): `=SUMIFS(Transaksi!$E:$E,Transaksi!$F:$F,$A2,Transaksi!$C:$C,"Pengeluaran")+SUMIFS(Transaksi!$E:$E,Transaksi!$F:$F,$A2,Transaksi!$C:$C,"Piutang")`
- `saldo_akhir` (E): `=B2+C2-D2`

**Budget** (`bulan_tahun` berformat teks `2026-12`):
- `batas_harian` (C): `=B2/DAY(EOMONTH(DATE(VALUE(LEFT(A2,4)),VALUE(RIGHT(A2,2)),1),0))`
- `terpakai_bulanan` (D): `=SUMIFS(Transaksi!$E:$E,Transaksi!$C:$C,"Pengeluaran",Transaksi!$B:$B,A2&"*")`
- `sisa_budget` (E): `=B2-D2`

Baris Budget bulan baru dibuat otomatis (total budget menyalin bulan sebelumnya).

## B. Jalankan Flutter
```bash
cd dompetku
bash setup.sh          # sekali saja (butuh Flutter SDK 3.x terpasang)
flutter run            # uji di HP/emulator
flutter build apk --release
# hasil: build/app/outputs/flutter-apk/app-release.apk
```
(Opsional APK per arsitektur yang lebih kecil: `flutter build apk --release --split-per-abi`.)

Jika tidak memakai `setup.sh`: jalankan `flutter create --platforms android .` lalu tambahkan
`<uses-permission android:name="android.permission.INTERNET"/>` di `android/app/src/main/AndroidManifest.xml`
(wajib untuk build release).

## C. Hubungkan aplikasi
Buka tab **Profil** → isi **URL Web App** → *Tes Koneksi* → *Simpan & Sinkron*.
Tanpa URL, aplikasi berjalan dalam **mode demo** (data contoh sesuai desain).

## Fitur
- Dashboard: header (sapaan, notifikasi, pemilih bulan, switch tema), kartu Total Saldo + Cash/BCA/BRI, Pengeluaran & Pemasukan Tip, Budget Sebulan, grafik Pengeluaran Perhari (Sen–Min) + status Batas Harian (Aman/Waspada/Melebihi), Hutang & Piutang (ketuk untuk daftar + "Tandai lunas"), Rincian Pembayaran, bottom nav dengan tombol bulat **Bayar**.
- Form input: tab tipe, nominal besar + kalkulator, kategori cepat, sumber dana + saldo, kontrol budget & tip manual (Ke Cash/BCA/BRI), hutang/piutang + kontak teman, catatan, **SIMPAN TRANSAKSI**.
- Responsif & offline: update lokal instan (optimistic), cache per bulan, antrean kirim ulang otomatis, anti data ganda (id unik).
- Opsional keamanan: isi `API_TOKEN` di `Code.gs` dan token yang sama di Profil.

## Catatan
- Kontak teman memakai daftar nama yang tersimpan (tidak meminta izin kontak HP).
- "Tandai lunas" hanya mengubah status; saldo dompet tidak otomatis berubah — catat pelunasan sebagai transaksi biasa bila perlu.
