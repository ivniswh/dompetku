import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/glass_card.dart';

class AnalisisScreen extends StatelessWidget {
  const AnalisisScreen({super.key});

  Widget _bars(Palette p, Map<String, double> data, Color color) {
    if (data.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text('Belum ada data.', style: TextStyle(color: p.muted, fontSize: 13)),
      );
    }
    final entries = data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold(0.0, (a, e) => a + e.value);
    return Column(
      children: [
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                Row(children: [
                  Expanded(
                      child: Text(e.key,
                          style: TextStyle(fontWeight: FontWeight.w600, color: p.text, fontSize: 13))),
                  Text('${rupiah(e.value)}  (${total <= 0 ? 0 : (e.value / total * 100).round()}%)',
                      style: TextStyle(color: p.muted, fontSize: 12)),
                ]),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: total <= 0 ? 0 : e.value / total,
                    minHeight: 7,
                    backgroundColor: p.surfaceAlt,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = Palette.of(context);
    final d = s.data;

    final byCat = <String, double>{};
    final bySrc = <String, double>{};
    var masuk = 0.0, keluar = 0.0;
    for (final t in d.transaksi) {
      if (t.tipe == 'Pengeluaran') {
        byCat[t.kategori] = (byCat[t.kategori] ?? 0) + t.nominal;
        bySrc[t.sumberDana] = (bySrc[t.sumberDana] ?? 0) + t.nominal;
      }
      if (t.isIncome) {
        masuk += t.nominal;
      } else {
        keluar += t.nominal;
      }
    }

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: p.emerald,
        onRefresh: s.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(children: [
              Expanded(
                child: Text('Analisis',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
              ),
              GestureDetector(
                onTap: () => showMonthPicker(context),
                child: Text('${monthLabel(s.month)} ▾',
                    style: TextStyle(color: p.accent, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: GlassCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Uang Masuk', style: TextStyle(fontSize: 12, color: p.muted)),
                    const SizedBox(height: 4),
                    FittedBox(
                        child: Text(rupiah(masuk),
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800, color: p.accent))),
                  ]),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Uang Keluar', style: TextStyle(fontSize: 12, color: p.muted)),
                    const SizedBox(height: 4),
                    FittedBox(
                        child: Text(rupiah(keluar),
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800, color: p.danger))),
                  ]),
                ),
              ),
            ]),
            const SectionTitle('Pengeluaran per Kategori'),
            GlassCard(child: _bars(p, byCat, p.emerald)),
            const SectionTitle('Pengeluaran per Sumber Dana'),
            GlassCard(child: _bars(p, bySrc, p.gold)),
          ],
        ),
      ),
    );
  }
}
