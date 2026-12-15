import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';

enum TxType { pengeluaran, tip, hutang }

class InputSheet extends StatefulWidget {
  const InputSheet({super.key});

  @override
  State<InputSheet> createState() => _InputSheetState();
}

class _InputSheetState extends State<InputSheet> {
  TxType _type = TxType.pengeluaran;
  String _category = 'Kuliner';
  String _account = 'BCA';
  bool _iBorrow = true; // true = Saya Berhutang, false = Teman Berhutang
  bool _saving = false;

  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _borrowFrom = TextEditingController();
  final _lentTo = TextEditingController();

  static const _categories = [
    ['Kuliner', 'Kuliner / Makan'],
    ['Transportasi', 'Transportasi'],
    ['Belanja', 'Belanja'],
    ['Lainnya', 'Lainnya'],
  ];

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _borrowFrom.dispose();
    _lentTo.dispose();
    super.dispose();
  }

  Widget _label(Palette p, String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 7),
        child: Text(t,
            style: TextStyle(
                fontSize: 11, letterSpacing: 0.8, fontWeight: FontWeight.w800, color: p.muted)),
      );

  Widget _typeTab(Palette p, String label, TxType t, {Widget? leading}) {
    final sel = _type == t;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _type = t),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: sel ? p.emerald : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leading != null) ...[leading, const SizedBox(width: 4)],
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                        color: sel ? Colors.white : p.text)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _accountTile(Palette p, DashboardData d, String akun) {
    final sel = _account == akun;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _account = akun),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: sel ? p.emerald.withOpacity(0.12) : p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sel ? p.emerald : p.border, width: sel ? 1.5 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(sel ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    size: 16, color: sel ? p.accent : p.muted),
                const SizedBox(width: 5),
                Text(akun,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.text)),
              ]),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(rupiah(d.wallet(akun).saldoAkhir),
                    style: TextStyle(fontSize: 11, color: sel ? p.accent : p.muted)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _debtTab(Palette p, String title, String sub, bool borrow) {
    final sel = _type == TxType.hutang && _iBorrow == borrow;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _type = TxType.hutang;
          _iBorrow = borrow;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: sel ? p.surface : p.surfaceAlt,
            border: Border(
              bottom: BorderSide(color: sel ? p.emerald : p.border, width: sel ? 2 : 1),
            ),
          ),
          child: Column(children: [
            Text(title,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                    color: p.text)),
            Text(sub, style: TextStyle(fontSize: 10, color: p.muted)),
          ]),
        ),
      ),
    );
  }

  Widget _miniField(Palette p, String label, TextEditingController c, bool borrow) {
    final active = _type == TxType.hutang && _iBorrow == borrow;
    return Expanded(
      child: Opacity(
        opacity: active ? 1 : 0.55,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: p.muted)),
            const SizedBox(height: 4),
            TextField(
              controller: c,
              style: TextStyle(fontSize: 13, color: p.text),
              textCapitalization: TextCapitalization.words,
              onTap: () => setState(() {
                _type = TxType.hutang;
                _iBorrow = borrow;
              }),
              decoration: fieldDecoration(p, 'Pilih Teman / Kontak'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCalculator(Palette p) async {
    final c = TextEditingController(text: parseNominal(_amount.text) > 0 ? parseNominal(_amount.text).toStringAsFixed(0) : '');
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        final v = evalExpression(c.text);
        return AlertDialog(
          title: const Text('Kalkulator'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: c,
                autofocus: true,
                onChanged: (_) => setD(() {}),
                decoration: const InputDecoration(hintText: 'contoh: 25000*3 + 12500'),
              ),
              const SizedBox(height: 12),
              Text(v == null ? '= -' : '= ${rupiah(v)}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Operator: + - * / ( )', style: TextStyle(fontSize: 11, color: p.muted)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            TextButton(
              onPressed: v == null || v <= 0 ? null : () => Navigator.pop(ctx, v),
              child: const Text('Pakai'),
            ),
          ],
        );
      }),
    );
    c.dispose();
    if (result != null) {
      _amount.text = thousands(result.round().toString());
      setState(() {});
    }
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _save() async {
    final s = context.read<AppState>();
    final nominal = parseNominal(_amount.text);
    if (nominal <= 0) {
      _toast('Masukkan nominal terlebih dahulu.');
      return;
    }
    String friend = '';
    if (_type == TxType.hutang) {
      friend = (_iBorrow ? _borrowFrom : _lentTo).text.trim();
      if (friend.isEmpty) {
        _toast('Pilih atau isi nama teman.');
        return;
      }
    }

    late final String tipe;
    late final String kategori;
    switch (_type) {
      case TxType.pengeluaran:
        tipe = 'Pengeluaran';
        kategori = _category;
        break;
      case TxType.tip:
        tipe = 'Tip';
        kategori = 'Pemasukan Tip';
        break;
      case TxType.hutang:
        tipe = _iBorrow ? 'Hutang' : 'Piutang';
        kategori = tipe;
        break;
    }

    final keluar = tipe == 'Pengeluaran' || tipe == 'Piutang';
    if (keluar && nominal > s.data.wallet(_account).saldoAkhir) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Saldo tidak cukup'),
          content: Text(
              'Saldo $_account ${rupiah(s.data.wallet(_account).saldoAkhir)} lebih kecil dari ${rupiah(nominal)}. Tetap simpan?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Tetap Simpan')),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!mounted) return;

    setState(() => _saving = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final tx = TxItem(
      id: newId(),
      tanggal: nowStamp(),
      tipe: tipe,
      kategori: kategori,
      nominal: nominal,
      sumberDana: _account,
      namaTeman: friend,
      catatan: _note.text.trim(),
    );
    final msg = await s.addTransaction(tx);
    nav.pop();
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = Palette.of(context);
    final d = s.data;
    final isTip = _type == TxType.tip;
    final sisaHari = d.budget.batasHarian - d.hariIni;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final subtitle = _type == TxType.pengeluaran
        ? 'Bayar & Catat'
        : isTip
            ? 'Terima & Catat'
            : (_iBorrow ? 'Catat Hutang' : 'Catat Piutang');

    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(4))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
            child: Row(children: [
              Expanded(
                child: Text('INPUT TRANSAKSI & PEMBAYARAN',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: p.text)),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.close_rounded, color: p.muted),
              ),
            ]),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---- Tab tipe ----
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: p.surfaceAlt,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(children: [
                      _typeTab(p, 'Pengeluaran', TxType.pengeluaran),
                      _typeTab(p, 'Pemasukan / Tip', TxType.tip,
                          leading: Icon(Icons.star_rounded, size: 14, color: p.gold)),
                      _typeTab(p, 'Hutang Piutang', TxType.hutang),
                    ]),
                  ),
                  const SizedBox(height: 14),

                  // ---- Nominal & kategori ----
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.border),
                      boxShadow: [BoxShadow(color: p.shadow, blurRadius: 12, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(
                            child: TextField(
                              controller: _amount,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                RupiahInputFormatter(),
                              ],
                              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: p.text),
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                hintText: '0',
                                hintStyle: TextStyle(
                                    fontSize: 30, fontWeight: FontWeight.w800, color: p.border),
                                prefixText: 'Rp ',
                                prefixStyle: TextStyle(
                                    fontSize: 30, fontWeight: FontWeight.w800, color: p.text),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _openCalculator(p),
                            icon: Icon(Icons.calculate_outlined, color: p.muted),
                          ),
                        ]),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final c in _categories)
                              PillChip(
                                label: c[1],
                                selected: _type == TxType.pengeluaran && _category == c[0],
                                onTap: () => setState(() {
                                  _type = TxType.pengeluaran;
                                  _category = c[0];
                                }),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // ---- Sumber dana ----
                  _label(p, isTip ? 'MASUK KE AKUN / SALDO' : 'SUMBER DANA / SALDO'),
                  Row(children: [
                    for (var i = 0; i < kAkun.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      _accountTile(p, d, kAkun[i]),
                    ],
                  ]),

                  // ---- Kontrol budget & tip ----
                  _label(p, 'KONTROL BUDGET & TIP'),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.emerald.withOpacity(p.isDark ? 0.14 : 0.07),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.emerald.withOpacity(0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(children: [
                            const TextSpan(text: 'Sisa Budget Bulan Ini: '),
                            TextSpan(
                                text: rupiah(d.budget.sisa),
                                style: TextStyle(color: p.accent, fontWeight: FontWeight.w800)),
                            const TextSpan(text: '  •  Sisa Hari Ini: '),
                            TextSpan(
                                text: rupiah(sisaHari),
                                style: TextStyle(
                                    color: sisaHari < 0 ? p.danger : p.accent,
                                    fontWeight: FontWeight.w800)),
                          ]),
                          style: TextStyle(fontSize: 11.5, color: p.muted),
                        ),
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(
                            child: Text('Input sebagai Pemasukan Tip? (Manual)',
                                style: TextStyle(
                                    fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text)),
                          ),
                          Switch(
                            value: isTip,
                            onChanged: (v) =>
                                setState(() => _type = v ? TxType.tip : TxType.pengeluaran),
                          ),
                        ]),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final a in kAkun)
                              PillChip(
                                label: 'Ke $a',
                                selected: isTip && _account == a,
                                onTap: () => setState(() {
                                  _type = TxType.tip;
                                  _account = a;
                                }),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // ---- Hutang & piutang ----
                  _label(p, 'HUTANG & PIUTANG'),
                  Opacity(
                    opacity: _type == TxType.hutang ? 1 : 0.6,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Row(children: [
                            _debtTab(p, 'Saya Berhutang', '(Hutang ke Teman)', true),
                            _debtTab(p, 'Teman Berhutang', '(Piutang Saya)', false),
                          ]),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  _miniField(p, 'Pinjam dari:', _borrowFrom, true),
                                  const SizedBox(width: 10),
                                  _miniField(p, 'Dipinjam oleh:', _lentTo, false),
                                ]),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final n in s.allContacts)
                                      PillChip(
                                        label: n,
                                        selected: false,
                                        leading: Avatar(n, size: 18),
                                        onTap: () => setState(() {
                                          _type = TxType.hutang;
                                          (_iBorrow ? _borrowFrom : _lentTo).text = n;
                                        }),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ---- Catatan ----
                  const SizedBox(height: 14),
                  TextField(
                    controller: _note,
                    style: TextStyle(fontSize: 13.5, color: p.text),
                    decoration: fieldDecoration(p, 'Catatan: Makan siang bersama tim'),
                  ),
                  const SizedBox(height: 14),

                  // ---- Simpan ----
                  GestureDetector(
                    onTap: _saving ? null : _save,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        gradient: Palette.emeraldGradient,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.gold.withOpacity(0.5)),
                        boxShadow: [
                          BoxShadow(
                              color: p.emerald.withOpacity(0.4),
                              blurRadius: 14,
                              offset: const Offset(0, 6)),
                        ],
                      ),
                      child: _saving
                          ? const Center(
                              child: SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.5, color: Colors.white)))
                          : Column(children: [
                              const Text('SIMPAN TRANSAKSI',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5)),
                              Text(subtitle,
                                  style: TextStyle(
                                      color: Colors.white.withOpacity(0.8), fontSize: 11)),
                            ]),
                    ),
                  ),
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 4),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
