import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'analisis_screen.dart';
import 'dashboard_screen.dart';
import 'input_sheet.dart';
import 'profil_screen.dart';
import 'transaksi_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _openInput() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const InputSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(onSeeAll: () => setState(() => _index = 2)),
          const AnalisisScreen(),
          const TransaksiScreen(),
          const ProfilScreen(),
        ],
      ),
      bottomNavigationBar: _BottomBar(
        index: _index,
        onTap: (i) => setState(() => _index = i),
        onPay: _openInput,
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onPay;
  const _BottomBar({required this.index, required this.onTap, required this.onPay});

  Widget _item(BuildContext context, int i, IconData icon, String label) {
    final p = Palette.of(context);
    final sel = index == i;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(i),
        child: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: sel ? p.accent : p.muted),
              const SizedBox(height: 3),
              Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                      color: sel ? p.accent : p.muted)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final bottom = MediaQuery.of(context).padding.bottom;
    return SizedBox(
      height: 96 + bottom,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 66 + bottom,
            child: Container(
              padding: EdgeInsets.only(bottom: bottom),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(top: BorderSide(color: p.border)),
                boxShadow: [BoxShadow(color: p.shadow, blurRadius: 20, offset: const Offset(0, -4))],
              ),
              child: Row(
                children: [
                  _item(context, 0, Icons.home_rounded, 'Dashboard'),
                  _item(context, 1, Icons.pie_chart_rounded, 'Analisis'),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('Bayar',
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w700, color: p.accent)),
                      ),
                    ),
                  ),
                  _item(context, 2, Icons.receipt_long_rounded, 'Transaksi'),
                  _item(context, 3, Icons.person_rounded, 'Profil'),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: onPay,
                child: Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: Palette.emeraldGradient,
                    border: Border.all(color: p.surface, width: 4),
                    boxShadow: [
                      BoxShadow(
                          color: p.gold.withOpacity(0.45), blurRadius: 16, spreadRadius: 1),
                      BoxShadow(
                          color: p.emerald.withOpacity(0.5),
                          blurRadius: 14,
                          offset: const Offset(0, 6)),
                    ],
                  ),
                  child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 30),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
