import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/glass_card.dart';
import '../widgets/tx_tile.dart';

class DashboardScreen extends StatelessWidget {
  final VoidCallback onSeeAll;
  const DashboardScreen({super.key, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = Palette.of(context);
    final d = s.data;
    final recent = d.transaksi.take(5).toList();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: p.emerald,
        onRefresh: s.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _Header(s: s),
            const SizedBox(height: 12),
            if (s.isDemo)
              _Banner(
                color: p.gold,
                icon: Icons.info_outline_rounded,
                text: 'Mode demo — buka tab Profil lalu isi URL Web App agar tersambung ke Google Sheets.',
              ),
            if (s.error != null)
              _Banner(color: p.danger, icon: Icons.cloud_off_rounded, text: s.error!),
            if (s.loading) const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: LinearProgressIndicator(minHeight: 2),
            ),
            _BalanceCard(d: d),
            const SizedBox(height: 14),
            _SummaryRow(d: d),
            const SizedBox(height: 12),
            _BudgetCard(d: d),
            const SizedBox(height: 12),
            _DailyCard(d: d),
            const SectionTitle('Hutang & Piutang'),
            _DebtRow(d: d),
            SectionTitle(
              'Rincian Pembayaran',
              trailing: GestureDetector(
                onTap: onSeeAll,
                child: Text('Lihat Semua',
                    style: TextStyle(color: p.accent, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: recent.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Text('Belum ada transaksi bulan ini.\nTekan tombol Bayar untuk mulai mencatat.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: p.muted, fontSize: 13)),
                      ),
                    )
                  : Column(children: [for (final t in recent) TxTile(tx: t)]),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String text;
  const _Banner({required this.color, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: p.text))),
      ]),
    );
  }
}

class _Header extends StatelessWidget {
  final AppState s;
  const _Header({required this.s});

  void _showAlerts(BuildContext context) {
    final d = s.data;
    final items = <String>[];
    if (s.pendingCount > 0) {
      items.add('${s.pendingCount} transaksi menunggu dikirim ke Google Sheets.');
    }
    if (d.budget.total > 0 && d.budget.persenTerpakai >= 80) {
      items.add('Budget bulan ini sudah terpakai ${d.budget.persenTerpakai}%.');
    }
    if (d.budget.batasHarian > 0 && d.hariIni > d.budget.batasHarian) {
      items.add('Pengeluaran hari ini melebihi batas harian.');
    }
    if (d.hutangKeTemanTotal > 0) {
      items.add('Kamu masih berhutang ${rupiah(d.hutangKeTemanTotal)} ke ${d.hutangKeTemanOrang} orang.');
    }
    if (s.isDemo) items.add('Belum terhubung ke Google Sheets (mode demo).');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Notifikasi'),
        content: items.isEmpty
            ? const Text('Semua aman, tidak ada pemberitahuan. ✅')
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final i in items) Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text('• $i'),
                )],
              ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final dark = p.isDark;
    return Row(
      children: [
        Flexible(
          child: Text('Halo, ${s.userName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(width: 2),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => _showAlerts(context),
          icon: Badge(
            isLabelVisible: s.pendingCount > 0,
            label: Text('${s.pendingCount}'),
            child: Icon(Icons.notifications_none_rounded, color: p.muted),
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: () => showMonthPicker(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.border),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.calendar_month_rounded, size: 15, color: p.muted),
              const SizedBox(width: 5),
              Text(monthLabel(s.month),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text)),
              Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: p.muted),
            ]),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () => s.setDark(!dark),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.surface,
              shape: BoxShape.circle,
              border: Border.all(color: p.border),
            ),
            child: Icon(dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                size: 18, color: dark ? p.gold : p.emerald),
          ),
        ),
      ],
    );
  }
}

class _WavePainter extends CustomPainter {
  final Color color;
  _WavePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final path = Path()..moveTo(size.width * 0.35, size.height + i * 6.0);
      path.cubicTo(size.width * 0.55, size.height * (0.2 + i * 0.1), size.width * 0.75,
          size.height * (1.0 - i * 0.1), size.width, size.height * (0.1 + i * 0.12));
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) => old.color != color;
}

class _BalanceCard extends StatelessWidget {
  final DashboardData d;
  const _BalanceCard({required this.d});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final icons = {
      'Cash': Icons.payments_rounded,
      'BCA': Icons.account_balance_rounded,
      'BRI': Icons.account_balance_wallet_rounded,
    };
    return Container(
      decoration: BoxDecoration(
        gradient: Palette.emeraldGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.gold.withOpacity(0.7), width: 1.2),
        boxShadow: [BoxShadow(color: p.emerald.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: CustomPaint(
          painter: _WavePainter(p.gold.withOpacity(0.28)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TOTAL SALDO',
                    style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withOpacity(0.8))),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(rupiah(d.totalSaldo),
                      style: const TextStyle(
                          fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    for (var i = 0; i < kAkun.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withOpacity(0.22)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Icon(icons[kAkun[i]], size: 14, color: p.gold.withOpacity(0.95)),
                                const SizedBox(width: 4),
                                Text(kAkun[i],
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white.withOpacity(0.9))),
                              ]),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(rupiah(d.wallet(kAkun[i]).saldoAkhir),
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final DashboardData d;
  const _SummaryRow({required this.d});

  Widget _card(BuildContext context,
      {required IconData icon,
      required Color color,
      required String label,
      required String value,
      String? chip}) {
    final p = Palette.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle),
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: p.muted, fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
          ),
          if (chip != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: p.gold.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(chip,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.gold)),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _card(context,
                icon: Icons.schedule_rounded,
                color: p.danger,
                label: 'Pengeluaran',
                value: rupiah(d.pengeluaranBulan)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _card(context,
                icon: Icons.star_rounded,
                color: p.gold,
                label: 'Pemasukan Tip',
                value: rupiah(d.tipBulan),
                chip: 'Di luar gaji bulanan'),
          ),
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final DashboardData d;
  const _BudgetCard({required this.d});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final b = d.budget;
    final warn = b.persen >= 0.9;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text.rich(TextSpan(children: [
                TextSpan(
                    text: 'Budget Sebulan (${monthName(d.month)})',
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                TextSpan(
                    text: '  •  Terpakai ${b.persenTerpakai}%',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: warn ? p.danger : p.accent)),
              ]), style: const TextStyle(fontSize: 12.5)),
            ),
            Text('Sisa Budget', style: TextStyle(fontSize: 11, color: p.muted)),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: b.persen,
              minHeight: 9,
              backgroundColor: p.surfaceAlt,
              valueColor: AlwaysStoppedAnimation(warn ? p.danger : p.emerald),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${rupiah(b.terpakai)} / ${rupiah(b.total)}',
                  style: TextStyle(fontSize: 12, color: p.muted)),
              Text(rupiah(b.sisa),
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: b.sisa < 0 ? p.danger : p.accent)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  final DashboardData d;
  const _DailyCard({required this.d});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final limit = d.budget.batasHarian;
    final ratio = limit <= 0 ? 0.0 : d.hariIni / limit;
    final status = limit <= 0
        ? '-'
        : ratio > 1
            ? 'Melebihi'
            : ratio >= 0.8
                ? 'Waspada'
                : 'Aman';
    final statusColor = ratio > 1 ? p.danger : (ratio >= 0.8 ? p.gold : p.accent);
    final maxV = math.max(limit, d.weekly.fold<double>(0, (a, b) => math.max(a, b)));
    final todayIdx = DateTime.now().weekday - 1;
    const labels = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pengeluaran Perhari',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.text)),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                width: 130,
                height: 70,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (i) {
                    final v = d.weekly[i];
                    final h = maxV <= 0 ? 4.0 : (v / maxV * 46).clamp(4.0, 46.0).toDouble();
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          width: 9,
                          height: h,
                          decoration: BoxDecoration(
                            color: i == todayIdx ? p.gold : p.emerald.withOpacity(0.85),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(labels[i],
                            style: TextStyle(
                                fontSize: 10,
                                color: i == todayIdx ? p.gold : p.muted,
                                fontWeight: FontWeight.w600)),
                      ],
                    );
                  }),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Hari ini', style: TextStyle(fontSize: 12, color: p.muted)),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(rupiah(d.hariIni),
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w800, color: p.text)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio.clamp(0.0, 1.0).toDouble(),
                        minHeight: 6,
                        backgroundColor: p.surfaceAlt,
                        valueColor: AlwaysStoppedAnimation(statusColor),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(text: 'Batas Harian: ${rupiah(limit)} '),
                        TextSpan(
                            text: '($status)',
                            style: TextStyle(color: statusColor, fontWeight: FontWeight.w700)),
                      ]),
                      style: TextStyle(fontSize: 11, color: p.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DebtRow extends StatelessWidget {
  final DashboardData d;
  const _DebtRow({required this.d});

  Widget _card(BuildContext context,
      {required IconData icon,
      required Color color,
      required String label,
      required double total,
      required int orang,
      required bool hutangKeTeman}) {
    final p = Palette.of(context);
    return GlassCard(
      onTap: () => showDebtsSheet(context, hutangKeTeman: hutangKeTeman),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle),
              child: Icon(icon, size: 17, color: color),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: p.muted, fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(rupiah(total),
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.text)),
          ),
          const SizedBox(height: 2),
          Text('$orang orang', style: TextStyle(fontSize: 11, color: p.muted)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Row(
      children: [
        Expanded(
          child: _card(context,
              icon: Icons.swap_horiz_rounded,
              color: p.danger,
              label: 'Hutang ke Teman',
              total: d.hutangKeTemanTotal,
              orang: d.hutangKeTemanOrang,
              hutangKeTeman: true),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _card(context,
              icon: Icons.swap_horiz_rounded,
              color: p.accent,
              label: 'Teman Hutang',
              total: d.temanHutangTotal,
              orang: d.temanHutangOrang,
              hutangKeTeman: false),
        ),
      ],
    );
  }
}
