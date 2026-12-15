import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/glass_card.dart';
import '../widgets/tx_tile.dart';

class TransaksiScreen extends StatefulWidget {
  const TransaksiScreen({super.key});

  @override
  State<TransaksiScreen> createState() => _TransaksiScreenState();
}

class _TransaksiScreenState extends State<TransaksiScreen> {
  String _filter = 'Semua';
  static const _filters = ['Semua', 'Pengeluaran', 'Tip', 'Hutang', 'Piutang'];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = Palette.of(context);
    final list = s.data.transaksi
        .where((t) => _filter == 'Semua' || t.tipe == _filter)
        .toList();

    final children = <Widget>[];
    String? lastDay;
    for (final t in list) {
      final day = t.tanggal.length >= 10 ? t.tanggal.substring(0, 10) : t.tanggal;
      if (day != lastDay) {
        lastDay = day;
        children.add(Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 4),
          child: Text(dayHeader(t.tanggal),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.muted)),
        ));
      }
      children.add(TxTile(tx: t));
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
                child: Text('Transaksi',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
              ),
              Text(monthLabel(s.month), style: TextStyle(color: p.muted, fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final f in _filters) ...[
                  PillChip(
                    label: f,
                    selected: _filter == f,
                    onTap: () => setState(() => _filter = f),
                  ),
                  const SizedBox(width: 8),
                ],
              ]),
            ),
            const SizedBox(height: 8),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: list.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(28),
                      child: Center(
                          child: Text('Tidak ada transaksi.', style: TextStyle(color: p.muted))),
                    )
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
            ),
          ],
        ),
      ),
    );
  }
}
