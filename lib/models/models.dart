import '../utils/format.dart';

double _d(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse('${v ?? ''}'.replaceAll(',', '.')) ?? 0;
}

String _s(dynamic v) => v == null ? '' : '$v';

List<Map<String, dynamic>> _list(dynamic v) => v is List
    ? v.map((e) => Map<String, dynamic>.from(e as Map)).toList()
    : <Map<String, dynamic>>[];

const List<String> kAkun = ['Cash', 'BCA', 'BRI'];

class Wallet {
  String akun;
  double saldoAwal;
  double totalMasuk;
  double totalKeluar;

  Wallet({
    required this.akun,
    this.saldoAwal = 0,
    this.totalMasuk = 0,
    this.totalKeluar = 0,
  });

  double get saldoAkhir => saldoAwal + totalMasuk - totalKeluar;

  factory Wallet.fromJson(Map<String, dynamic> j) => Wallet(
        akun: _s(j['akun']),
        saldoAwal: _d(j['saldo_awal']),
        totalMasuk: _d(j['total_masuk']),
        totalKeluar: _d(j['total_keluar']),
      );

  Map<String, dynamic> toJson() => {
        'akun': akun,
        'saldo_awal': saldoAwal,
        'total_masuk': totalMasuk,
        'total_keluar': totalKeluar,
        'saldo_akhir': saldoAkhir,
      };
}

class TxItem {
  final String id;
  final String tanggal; // yyyy-MM-dd HH:mm:ss
  final String tipe; // Pengeluaran | Tip | Hutang | Piutang
  final String kategori;
  final double nominal;
  final String sumberDana;
  final String namaTeman;
  final String catatan;

  const TxItem({
    required this.id,
    required this.tanggal,
    required this.tipe,
    required this.kategori,
    required this.nominal,
    required this.sumberDana,
    this.namaTeman = '',
    this.catatan = '',
  });

  /// Uang masuk ke akun: Tip & Hutang (pinjaman diterima).
  bool get isIncome => tipe == 'Tip' || tipe == 'Hutang';

  factory TxItem.fromJson(Map<String, dynamic> j) => TxItem(
        id: _s(j['id']),
        tanggal: _s(j['tanggal']),
        tipe: _s(j['tipe']),
        kategori: _s(j['kategori']),
        nominal: _d(j['nominal']),
        sumberDana: _s(j['sumber_dana']),
        namaTeman: _s(j['nama_teman']),
        catatan: _s(j['catatan']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'tanggal': tanggal,
        'tipe': tipe,
        'kategori': kategori,
        'nominal': nominal,
        'sumber_dana': sumberDana,
        'nama_teman': namaTeman,
        'catatan': catatan,
      };
}

class DebtItem {
  final String id;
  final String tanggal;
  final String jenis; // 'Hutang Ke Teman' | 'Teman Hutang'
  final String namaTeman;
  final double nominal;
  final String catatan;
  String status; // 'Belum Lunas' | 'Lunas'

  DebtItem({
    required this.id,
    required this.tanggal,
    required this.jenis,
    required this.namaTeman,
    required this.nominal,
    this.catatan = '',
    this.status = 'Belum Lunas',
  });

  bool get isHutangKeTeman => jenis == 'Hutang Ke Teman';
  bool get isOpen => status != 'Lunas';

  factory DebtItem.fromJson(Map<String, dynamic> j) => DebtItem(
        id: _s(j['id']),
        tanggal: _s(j['tanggal']),
        jenis: _s(j['jenis']),
        namaTeman: _s(j['nama_teman']),
        nominal: _d(j['nominal']),
        catatan: _s(j['catatan']),
        status: _s(j['status']).isEmpty ? 'Belum Lunas' : _s(j['status']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'tanggal': tanggal,
        'jenis': jenis,
        'nama_teman': namaTeman,
        'nominal': nominal,
        'catatan': catatan,
        'status': status,
      };
}

class BudgetInfo {
  double total;
  double batasHarian;
  double terpakai;

  BudgetInfo({this.total = 0, this.batasHarian = 0, this.terpakai = 0});

  double get sisa => total - terpakai;
  double get persen =>
      total <= 0 ? 0 : (terpakai / total).clamp(0.0, 1.0).toDouble();
  int get persenTerpakai => total <= 0 ? 0 : (terpakai / total * 100).round();
  int get persenSisa => total <= 0 ? 0 : (100 - persenTerpakai).clamp(0, 100);
}

class DashboardData {
  String month;
  List<Wallet> wallets;
  double pengeluaranBulan;
  double tipBulan;
  double hariIni;
  BudgetInfo budget;
  List<double> weekly; // Senin..Minggu (minggu berjalan)
  List<TxItem> transaksi; // transaksi bulan terpilih, terbaru dulu
  List<DebtItem> debts; // hanya yang Belum Lunas
  List<String> kontak;

  DashboardData({
    required this.month,
    required this.wallets,
    this.pengeluaranBulan = 0,
    this.tipBulan = 0,
    this.hariIni = 0,
    required this.budget,
    required this.weekly,
    required this.transaksi,
    required this.debts,
    required this.kontak,
  });

  factory DashboardData.empty(String month) => DashboardData(
        month: month,
        wallets: kAkun.map((a) => Wallet(akun: a)).toList(),
        budget: BudgetInfo(),
        weekly: List<double>.filled(7, 0),
        transaksi: [],
        debts: [],
        kontak: [],
      );

  factory DashboardData.demo(String month) {
    final now = DateTime.now();
    String st(int minutesAgo) =>
        stampOf(now.subtract(Duration(minutes: minutesAgo)));
    final inMonth = month == currentMonthKey();
    String ts(int m) => inMonth ? st(m) : '$month-15 12:00:00';
    return DashboardData(
      month: month,
      wallets: [
        Wallet(akun: 'Cash', saldoAwal: 250000),
        Wallet(akun: 'BCA', saldoAwal: 9100000),
        Wallet(akun: 'BRI', saldoAwal: 5500000),
      ],
      pengeluaranBulan: 4250000,
      tipBulan: 1850000,
      hariIni: 145000,
      budget: BudgetInfo(total: 10000000, batasHarian: 250000, terpakai: 6500000),
      weekly: [120000, 95000, 160000, 110000, 140000, 60000, 145000],
      transaksi: [
        TxItem(id: 'd1', tanggal: ts(30), tipe: 'Pengeluaran', kategori: 'Kuliner',
            nominal: 45000, sumberDana: 'Cash', catatan: 'Kopi & Makan Siang'),
        TxItem(id: 'd2', tanggal: ts(120), tipe: 'Pengeluaran', kategori: 'Transportasi',
            nominal: 50000, sumberDana: 'BCA', catatan: 'Bensin & Transport'),
        TxItem(id: 'd3', tanggal: ts(300), tipe: 'Tip', kategori: 'Pemasukan Tip',
            nominal: 350000, sumberDana: 'BRI', catatan: 'Tip Jasa Jaringan'),
        TxItem(id: 'd4', tanggal: ts(600), tipe: 'Pengeluaran', kategori: 'Belanja',
            nominal: 250000, sumberDana: 'BCA', catatan: 'Belanja Bulanan'),
      ],
      debts: [
        DebtItem(id: 'h1', tanggal: ts(2000), jenis: 'Hutang Ke Teman', namaTeman: 'Andi', nominal: 150000),
        DebtItem(id: 'h2', tanggal: ts(3000), jenis: 'Hutang Ke Teman', namaTeman: 'Budi', nominal: 200000),
        DebtItem(id: 'p1', tanggal: ts(4000), jenis: 'Teman Hutang', namaTeman: 'Siti', nominal: 300000),
        DebtItem(id: 'p2', tanggal: ts(5000), jenis: 'Teman Hutang', namaTeman: 'Rian', nominal: 320000),
        DebtItem(id: 'p3', tanggal: ts(6000), jenis: 'Teman Hutang', namaTeman: 'Dewi', nominal: 200000),
      ],
      kontak: ['Andi', 'Budi', 'Siti', 'Rian'],
    );
  }

  factory DashboardData.fromJson(Map<String, dynamic> j) {
    final b = (j['budget'] is Map)
        ? Map<String, dynamic>.from(j['budget'] as Map)
        : <String, dynamic>{};
    final wallets = _list(j['wallets']).map(Wallet.fromJson).toList();
    for (final a in kAkun) {
      if (!wallets.any((w) => w.akun == a)) wallets.add(Wallet(akun: a));
    }
    final weekly = (j['weekly'] is List)
        ? (j['weekly'] as List).map((e) => _d(e)).toList()
        : <double>[];
    while (weekly.length < 7) {
      weekly.add(0);
    }
    return DashboardData(
      month: _s(j['month']),
      wallets: wallets,
      pengeluaranBulan: _d(j['pengeluaran_bulan']),
      tipBulan: _d(j['tip_bulan']),
      hariIni: _d(j['hari_ini']),
      budget: BudgetInfo(
        total: _d(b['total_budget_bulanan']),
        batasHarian: _d(b['batas_harian']),
        terpakai: _d(b['terpakai_bulanan']),
      ),
      weekly: weekly,
      transaksi: _list(j['transaksi']).map(TxItem.fromJson).toList(),
      debts: _list(j['hutang']).map(DebtItem.fromJson).toList(),
      kontak: (j['kontak'] is List)
          ? (j['kontak'] as List).map((e) => _s(e)).toList()
          : <String>[],
    );
  }

  Map<String, dynamic> toJson() => {
        'month': month,
        'wallets': wallets.map((w) => w.toJson()).toList(),
        'pengeluaran_bulan': pengeluaranBulan,
        'tip_bulan': tipBulan,
        'hari_ini': hariIni,
        'budget': {
          'total_budget_bulanan': budget.total,
          'batas_harian': budget.batasHarian,
          'terpakai_bulanan': budget.terpakai,
          'sisa_budget': budget.sisa,
        },
        'weekly': weekly,
        'transaksi': transaksi.map((t) => t.toJson()).toList(),
        'hutang': debts.map((t) => t.toJson()).toList(),
        'kontak': kontak,
      };

  // ---- Turunan ----
  double get totalSaldo => wallets.fold(0.0, (a, w) => a + w.saldoAkhir);

  Wallet wallet(String akun) => wallets.firstWhere(
        (w) => w.akun == akun,
        orElse: () => Wallet(akun: akun),
      );

  List<DebtItem> _open(bool hutangKeTeman) => debts
      .where((x) => x.isOpen && x.isHutangKeTeman == hutangKeTeman)
      .toList();

  double get hutangKeTemanTotal =>
      _open(true).fold(0.0, (a, x) => a + x.nominal);
  int get hutangKeTemanOrang => _open(true).map((x) => x.namaTeman).toSet().length;
  double get temanHutangTotal =>
      _open(false).fold(0.0, (a, x) => a + x.nominal);
  int get temanHutangOrang => _open(false).map((x) => x.namaTeman).toSet().length;

  /// Update lokal (optimistic) agar UI langsung responsif sebelum sinkron.
  void applyTx(TxItem t) {
    var i = wallets.indexWhere((w) => w.akun == t.sumberDana);
    if (i < 0) {
      wallets.add(Wallet(akun: t.sumberDana));
      i = wallets.length - 1;
    }
    final w = wallets[i];
    if (t.isIncome) {
      w.totalMasuk += t.nominal;
    } else {
      w.totalKeluar += t.nominal;
    }

    final inMonth = t.tanggal.length >= 7 && t.tanggal.substring(0, 7) == month;
    if (inMonth) {
      transaksi.insert(0, t);
      if (t.tipe == 'Pengeluaran') {
        pengeluaranBulan += t.nominal;
        budget.terpakai += t.nominal;
      }
      if (t.tipe == 'Tip') tipBulan += t.nominal;
    }

    if (t.tipe == 'Pengeluaran') {
      final dt = parseStamp(t.tanggal);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final monday = today.subtract(Duration(days: today.weekday - 1));
      final d0 = DateTime(dt.year, dt.month, dt.day);
      final diff = d0.difference(monday).inDays;
      if (diff >= 0 && diff < 7) weekly[diff] += t.nominal;
      if (d0 == today) hariIni += t.nominal;
    }

    if (t.tipe == 'Hutang' || t.tipe == 'Piutang') {
      debts.insert(
        0,
        DebtItem(
          id: t.id,
          tanggal: t.tanggal,
          jenis: t.tipe == 'Hutang' ? 'Hutang Ke Teman' : 'Teman Hutang',
          namaTeman: t.namaTeman,
          nominal: t.nominal,
          catatan: t.catatan,
        ),
      );
    }
    if (t.namaTeman.isNotEmpty && !kontak.contains(t.namaTeman)) {
      kontak.add(t.namaTeman);
    }
  }
}
