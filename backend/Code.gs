/**
 * DOMPETKU — Backend Google Apps Script (Google Sheets sebagai database)
 *
 * CARA PAKAI
 * 1. Buat Google Sheet baru -> menu Extensions > Apps Script.
 * 2. Tempel seluruh kode ini ke Code.gs (hapus isi lama).
 * 3. Buka Project Settings, centang "Show appsscript.json", lalu set "timeZone": "Asia/Jakarta".
 * 4. Pilih fungsi `setup` lalu klik Run (sekali saja, izinkan akses). 4 tab + rumus otomatis dibuat.
 * 5. Deploy > New deployment > Web app:
 *      Execute as : Me
 *      Who has access : Anyone
 *    Salin URL berakhiran /exec ke menu Profil di aplikasi.
 *    (Setiap mengubah kode: Deploy > Manage deployments > Edit > New version.)
 */

const SS_ID = '';            // kosong = spreadsheet tempat script ini terpasang
const TZ = 'Asia/Jakarta';
const API_TOKEN = '';        // opsional: isi string rahasia, lalu isi juga di aplikasi
const DEFAULT_BUDGET = 10000000;
const AKUN = ['Cash', 'BCA', 'BRI'];
const TIPE = ['Pengeluaran', 'Tip', 'Hutang', 'Piutang'];

const SHEET = {
  TRX: 'Transaksi',
  WAL: 'Dompet',
  BUD: 'Budget',
  DEBT: 'Hutang_Piutang',
};

// ===================================================================
// SETUP (jalankan sekali)
// ===================================================================
function setup() {
  const ss = getSS_();

  // ---- 1. Transaksi ----
  const trx = sheet_(SHEET.TRX, true);
  writeHeader_(trx, ['id', 'tanggal', 'tipe', 'kategori', 'nominal', 'sumber_dana', 'nama_teman', 'catatan']);
  trx.getRange('B2:B').setNumberFormat('@');           // tanggal disimpan sebagai teks
  trx.getRange('E2:E').setNumberFormat('#,##0');
  trx.getRange('C2:C').setDataValidation(
    SpreadsheetApp.newDataValidation().requireValueInList(TIPE, true).build());
  trx.getRange('F2:F').setDataValidation(
    SpreadsheetApp.newDataValidation().requireValueInList(AKUN, true).build());

  // ---- 2. Dompet ----
  const wal = sheet_(SHEET.WAL, true);
  writeHeader_(wal, ['akun', 'saldo_awal', 'total_masuk', 'total_keluar', 'saldo_akhir']);
  const awal = { Cash: 250000, BCA: 9100000, BRI: 5500000 }; // ubah sesuai saldo nyata kamu
  AKUN.forEach(function (a, i) {
    const r = i + 2;
    wal.getRange(r, 1, 1, 2).setValues([[a, awal[a]]]);
    wal.getRange(r, 3, 1, 3).setFormulas([[
      // total_masuk = Tip + Hutang (pinjaman diterima)
      '=SUMIFS(Transaksi!$E:$E,Transaksi!$F:$F,$A' + r + ',Transaksi!$C:$C,"Tip")' +
        '+SUMIFS(Transaksi!$E:$E,Transaksi!$F:$F,$A' + r + ',Transaksi!$C:$C,"Hutang")',
      // total_keluar = Pengeluaran + Piutang (uang dipinjamkan ke teman)
      '=SUMIFS(Transaksi!$E:$E,Transaksi!$F:$F,$A' + r + ',Transaksi!$C:$C,"Pengeluaran")' +
        '+SUMIFS(Transaksi!$E:$E,Transaksi!$F:$F,$A' + r + ',Transaksi!$C:$C,"Piutang")',
      '=B' + r + '+C' + r + '-D' + r,
    ]]);
  });
  wal.getRange('A5').setValue('TOTAL').setFontWeight('bold');
  wal.getRange('B5:E5').setFormulas([['=SUM(B2:B4)', '=SUM(C2:C4)', '=SUM(D2:D4)', '=SUM(E2:E4)']]).setFontWeight('bold');
  wal.getRange('B2:E5').setNumberFormat('#,##0');

  // ---- 3. Budget ----
  const bud = sheet_(SHEET.BUD, true);
  writeHeader_(bud, ['bulan_tahun', 'total_budget_bulanan', 'batas_harian', 'terpakai_bulanan', 'sisa_budget']);
  bud.getRange('A2:A').setNumberFormat('@');
  bud.getRange('B2:E').setNumberFormat('#,##0');
  ensureBudgetRow_(monthKey_(new Date()));

  // ---- 4. Hutang_Piutang ----
  const debt = sheet_(SHEET.DEBT, true);
  writeHeader_(debt, ['id', 'tanggal', 'jenis', 'nama_teman', 'nominal', 'catatan', 'status']);
  debt.getRange('B2:B').setNumberFormat('@');
  debt.getRange('E2:E').setNumberFormat('#,##0');
  debt.getRange('C2:C').setDataValidation(
    SpreadsheetApp.newDataValidation().requireValueInList(['Hutang Ke Teman', 'Teman Hutang'], true).build());
  debt.getRange('G2:G').setDataValidation(
    SpreadsheetApp.newDataValidation().requireValueInList(['Belum Lunas', 'Lunas'], true).build());

  // Rapikan: hapus "Sheet1" bawaan bila kosong
  const def = ss.getSheetByName('Sheet1') || ss.getSheetByName('Sheet 1') || ss.getSheetByName('Lembar1');
  if (def && ss.getSheets().length > 1 && def.getLastRow() === 0) ss.deleteSheet(def);
  SpreadsheetApp.flush();
}

// ===================================================================
// ENDPOINT
// ===================================================================
function doGet(e) {
  try {
    const p = (e && e.parameter) || {};
    checkToken_(p.token);
    const action = p.action || 'dashboard';
    if (action === 'ping') return json_({ ok: true, message: 'pong' });
    if (action === 'dashboard') return json_(buildDashboard_(p.month || monthKey_(new Date())));
    return json_({ ok: false, error: 'Aksi GET tidak dikenal: ' + action });
  } catch (err) {
    return json_({ ok: false, error: String(err && err.message ? err.message : err) });
  }
}

function doPost(e) {
  const lock = LockService.getScriptLock();
  let locked = false;
  try {
    lock.waitLock(20000);
    locked = true;
    const body = JSON.parse(e.postData.contents);
    checkToken_(body.token);
    switch (body.action) {
      case 'addTransaksi': return json_(addTransaksi_(body));
      case 'lunas':        return json_(setLunas_(body));
      case 'setBudget':    return json_(setBudget_(body));
      default:             return json_({ ok: false, error: 'Aksi POST tidak dikenal: ' + body.action });
    }
  } catch (err) {
    return json_({ ok: false, error: String(err && err.message ? err.message : err) });
  } finally {
    if (locked) { try { lock.releaseLock(); } catch (_) {} }
  }
}

// ===================================================================
// AKSI TULIS
// ===================================================================
function addTransaksi_(b) {
  const tipe = String(b.tipe || '');
  const akun = String(b.sumber_dana || '');
  const nominal = Number(b.nominal);
  if (TIPE.indexOf(tipe) < 0) throw new Error('Tipe tidak valid: ' + tipe);
  if (AKUN.indexOf(akun) < 0) throw new Error('Sumber dana tidak valid: ' + akun);
  if (!(nominal > 0)) throw new Error('Nominal harus lebih dari 0.');
  const nama = String(b.nama_teman || '').trim();
  if ((tipe === 'Hutang' || tipe === 'Piutang') && !nama) throw new Error('Nama teman wajib diisi.');

  const id = String(b.id || Utilities.getUuid());
  const trx = sheet_(SHEET.TRX);

  // Cegah data ganda bila aplikasi mengirim ulang (retry)
  const last = trx.getLastRow();
  if (last >= 2) {
    const ids = trx.getRange(2, 1, last - 1, 1).getValues();
    for (let i = 0; i < ids.length; i++) {
      if (String(ids[i][0]) === id) return { ok: true, id: id, duplicate: true };
    }
  }

  const tanggal = String(b.tanggal || Utilities.formatDate(new Date(), TZ, 'yyyy-MM-dd HH:mm:ss'));
  const kategori = String(b.kategori || '');
  const catatan = String(b.catatan || '');

  appendRow_(trx, [id, tanggal, tipe, kategori, nominal, akun, nama, catatan]);

  if (tipe === 'Hutang' || tipe === 'Piutang') {
    const jenis = tipe === 'Hutang' ? 'Hutang Ke Teman' : 'Teman Hutang';
    appendRow_(sheet_(SHEET.DEBT), [id, tanggal, jenis, nama, nominal, catatan, 'Belum Lunas']);
  }
  ensureBudgetRow_(tanggal.substring(0, 7));
  SpreadsheetApp.flush();
  return { ok: true, id: id };
}

function setLunas_(b) {
  const id = String(b.id || '');
  const sh = sheet_(SHEET.DEBT);
  const last = sh.getLastRow();
  if (last >= 2) {
    const ids = sh.getRange(2, 1, last - 1, 1).getValues();
    for (let i = 0; i < ids.length; i++) {
      if (String(ids[i][0]) === id) {
        sh.getRange(i + 2, 7).setValue('Lunas');
        return { ok: true };
      }
    }
  }
  throw new Error('Data hutang/piutang tidak ditemukan.');
}

function setBudget_(b) {
  const month = String(b.month || monthKey_(new Date()));
  const total = Number(b.total);
  if (!(total > 0)) throw new Error('Budget harus lebih dari 0.');
  const row = ensureBudgetRow_(month);
  sheet_(SHEET.BUD).getRange(row, 2).setValue(total);
  SpreadsheetApp.flush();
  return { ok: true };
}

// ===================================================================
// DASHBOARD
// ===================================================================
function buildDashboard_(month) {
  const budRow = ensureBudgetRow_(month);
  const trx = readTransaksi_();
  const debts = readDebts_();

  // --- Dompet: saldo_awal dari sheet, mutasi dihitung dari transaksi ---
  const wal = sheet_(SHEET.WAL);
  const walVals = wal.getRange(2, 1, AKUN.length, 2).getValues();
  const wallets = walVals.map(function (r) {
    const akun = String(r[0]);
    let masuk = 0, keluar = 0;
    trx.forEach(function (t) {
      if (t.sumber_dana !== akun) return;
      if (t.tipe === 'Tip' || t.tipe === 'Hutang') masuk += t.nominal;
      else if (t.tipe === 'Pengeluaran' || t.tipe === 'Piutang') keluar += t.nominal;
    });
    const awal = Number(r[1]) || 0;
    return { akun: akun, saldo_awal: awal, total_masuk: masuk, total_keluar: keluar, saldo_akhir: awal + masuk - keluar };
  });

  // --- Budget bulan terpilih ---
  const bv = sheet_(SHEET.BUD).getRange(budRow, 1, 1, 3).getValues()[0];
  const total = Number(bv[1]) || 0;
  const parts = month.split('-');
  const hari = new Date(Number(parts[0]), Number(parts[1]), 0).getDate();
  const batas = Number(bv[2]) || (total / hari);

  // --- Agregat bulan ---
  let pengeluaran = 0, tip = 0;
  const bulanIni = [];
  trx.forEach(function (t) {
    if (t.tanggal.substring(0, 7) !== month) return;
    bulanIni.push(t);
    if (t.tipe === 'Pengeluaran') pengeluaran += t.nominal;
    if (t.tipe === 'Tip') tip += t.nominal;
  });

  // --- Minggu berjalan (Senin..Minggu) & hari ini ---
  const now = new Date();
  const todayStr = Utilities.formatDate(now, TZ, 'yyyy-MM-dd');
  const u = Number(Utilities.formatDate(now, TZ, 'u')); // 1=Senin .. 7=Minggu
  const week = [];
  for (let i = 0; i < 7; i++) {
    week.push(Utilities.formatDate(new Date(now.getTime() + (i - (u - 1)) * 86400000), TZ, 'yyyy-MM-dd'));
  }
  const weekly = [0, 0, 0, 0, 0, 0, 0];
  let hariIni = 0;
  trx.forEach(function (t) {
    if (t.tipe !== 'Pengeluaran') return;
    const day = t.tanggal.substring(0, 10);
    const idx = week.indexOf(day);
    if (idx >= 0) weekly[idx] += t.nominal;
    if (day === todayStr) hariIni += t.nominal;
  });

  // --- Daftar transaksi bulan ini (terbaru dulu) ---
  bulanIni.sort(function (a, b) {
    if (a.tanggal === b.tanggal) return b._i - a._i;
    return a.tanggal < b.tanggal ? 1 : -1;
  });
  const transaksi = bulanIni.slice(0, 500).map(stripIdx_);

  // --- Hutang/piutang yang belum lunas + kontak ---
  const open = debts.filter(function (d) { return d.status !== 'Lunas'; });
  const kontak = [];
  debts.forEach(function (d) { if (d.nama_teman && kontak.indexOf(d.nama_teman) < 0) kontak.push(d.nama_teman); });

  return {
    ok: true,
    month: month,
    wallets: wallets,
    pengeluaran_bulan: pengeluaran,
    tip_bulan: tip,
    hari_ini: hariIni,
    budget: {
      total_budget_bulanan: total,
      batas_harian: batas,
      terpakai_bulanan: pengeluaran,
      sisa_budget: total - pengeluaran,
    },
    weekly: weekly,
    transaksi: transaksi,
    hutang: open,
    kontak: kontak,
  };
}

// ===================================================================
// HELPER
// ===================================================================
function getSS_() {
  return SS_ID ? SpreadsheetApp.openById(SS_ID) : SpreadsheetApp.getActiveSpreadsheet();
}

function sheet_(name, createIfMissing) {
  const ss = getSS_();
  let sh = ss.getSheetByName(name);
  if (!sh && createIfMissing) sh = ss.insertSheet(name);
  if (!sh) throw new Error('Tab "' + name + '" belum ada. Jalankan fungsi setup() dulu.');
  return sh;
}

function writeHeader_(sh, headers) {
  const r = sh.getRange(1, 1, 1, headers.length);
  r.setValues([headers]).setFontWeight('bold').setBackground('#0F7B5C').setFontColor('#FFFFFF');
  sh.setFrozenRows(1);
}

function appendRow_(sh, values) {
  const row = Math.max(sh.getLastRow(), 1) + 1;
  sh.getRange(row, 2).setNumberFormat('@'); // pastikan kolom tanggal tetap teks
  sh.getRange(row, 1, 1, values.length).setValues([values]);
}

function monthKey_(d) { return Utilities.formatDate(d, TZ, 'yyyy-MM'); }

function cellMonth_(v) {
  if (v instanceof Date) return Utilities.formatDate(v, TZ, 'yyyy-MM');
  return String(v).trim();
}

function fmtStamp_(v) {
  if (v instanceof Date) return Utilities.formatDate(v, TZ, 'yyyy-MM-dd HH:mm:ss');
  return String(v || '');
}

function ensureBudgetRow_(month) {
  const sh = sheet_(SHEET.BUD);
  const last = sh.getLastRow();
  let prev = DEFAULT_BUDGET;
  if (last >= 2) {
    const vals = sh.getRange(2, 1, last - 1, 2).getValues();
    for (let i = 0; i < vals.length; i++) {
      if (cellMonth_(vals[i][0]) === month) return i + 2;
    }
    prev = Number(vals[vals.length - 1][1]) || DEFAULT_BUDGET;
  }
  const r = Math.max(last, 1) + 1;
  sh.getRange(r, 1).setNumberFormat('@');
  sh.getRange(r, 1, 1, 2).setValues([[month, prev]]);
  sh.getRange(r, 3, 1, 3).setFormulas([[
    '=B' + r + '/DAY(EOMONTH(DATE(VALUE(LEFT(A' + r + ',4)),VALUE(RIGHT(A' + r + ',2)),1),0))',
    '=SUMIFS(Transaksi!$E:$E,Transaksi!$C:$C,"Pengeluaran",Transaksi!$B:$B,A' + r + '&"*")',
    '=B' + r + '-D' + r,
  ]]);
  sh.getRange(r, 2, 1, 4).setNumberFormat('#,##0');
  return r;
}

function readTransaksi_() {
  const sh = sheet_(SHEET.TRX);
  const last = sh.getLastRow();
  if (last < 2) return [];
  const vals = sh.getRange(2, 1, last - 1, 8).getValues();
  const out = [];
  vals.forEach(function (r, idx) {
    if (r[0] === '' || r[0] === null) return;
    out.push({
      id: String(r[0]),
      tanggal: fmtStamp_(r[1]),
      tipe: String(r[2]),
      kategori: String(r[3]),
      nominal: Number(r[4]) || 0,
      sumber_dana: String(r[5]),
      nama_teman: String(r[6]),
      catatan: String(r[7]),
      _i: idx,
    });
  });
  return out;
}

function readDebts_() {
  const sh = sheet_(SHEET.DEBT);
  const last = sh.getLastRow();
  if (last < 2) return [];
  const vals = sh.getRange(2, 1, last - 1, 7).getValues();
  const out = [];
  vals.forEach(function (r) {
    if (r[0] === '' || r[0] === null) return;
    out.push({
      id: String(r[0]),
      tanggal: fmtStamp_(r[1]),
      jenis: String(r[2]),
      nama_teman: String(r[3]),
      nominal: Number(r[4]) || 0,
      catatan: String(r[5]),
      status: String(r[6] || 'Belum Lunas'),
    });
  });
  return out;
}

function stripIdx_(t) {
  return { id: t.id, tanggal: t.tanggal, tipe: t.tipe, kategori: t.kategori, nominal: t.nominal,
           sumber_dana: t.sumber_dana, nama_teman: t.nama_teman, catatan: t.catatan };
}

function checkToken_(t) {
  if (API_TOKEN && String(t || '') !== API_TOKEN) throw new Error('Token API tidak valid.');
}

function json_(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(ContentService.MimeType.JSON);
}
