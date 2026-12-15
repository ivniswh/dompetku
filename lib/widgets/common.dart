import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

InputDecoration fieldDecoration(Palette p, String hint, {String? label}) {
  OutlineInputBorder b(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c),
      );
  return InputDecoration(
    hintText: hint,
    labelText: label,
    hintStyle: TextStyle(color: p.muted, fontSize: 13),
    isDense: true,
    filled: true,
    fillColor: p.surfaceAlt.withOpacity(p.isDark ? 0.6 : 0.7),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    enabledBorder: b(p.border),
    focusedBorder: b(p.emerald),
    border: b(p.border),
  );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.text)),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class PillChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;
  const PillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? p.emerald.withOpacity(0.16) : p.surface.withOpacity(0.6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? p.emerald : p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 5)],
            Text(label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? p.accent : p.text,
                )),
          ],
        ),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  final String name;
  final double size;
  const Avatar(this.name, {super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final colors = [p.emerald, p.gold, const Color(0xFF3B82F6), const Color(0xFFE0568B)];
    final c = colors[(name.isEmpty ? 0 : name.codeUnitAt(0)) % colors.length];
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: c.withOpacity(0.85),
      child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
          style: TextStyle(color: Colors.white, fontSize: size * 0.5, fontWeight: FontWeight.w700)),
    );
  }
}

void showMonthPicker(BuildContext context) {
  final s = context.read<AppState>();
  final p = Palette.of(context);
  showModalBottomSheet(
    context: context,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          for (final m in recentMonthKeys())
            ListTile(
              title: Text(monthLabel(m),
                  style: TextStyle(
                      color: p.text,
                      fontWeight: m == s.month ? FontWeight.w700 : FontWeight.w500)),
              trailing: m == s.month ? Icon(Icons.check_rounded, color: p.accent) : null,
              onTap: () {
                Navigator.pop(ctx);
                s.setMonth(m);
              },
            ),
        ],
      ),
    ),
  );
}

void showDebtsSheet(BuildContext context, {required bool hutangKeTeman}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DebtsSheet(hutangKeTeman: hutangKeTeman),
  );
}

class _DebtsSheet extends StatelessWidget {
  final bool hutangKeTeman;
  const _DebtsSheet({required this.hutangKeTeman});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = Palette.of(context);
    final items = s.data.debts
        .where((x) => x.isOpen && x.isHutangKeTeman == hutangKeTeman)
        .toList();
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(children: [
                Expanded(
                  child: Text(hutangKeTeman ? 'Hutang ke Teman' : 'Teman Hutang ke Saya',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.text)),
                ),
                Text(
                  rupiah(items.fold(0.0, (a, x) => a + x.nominal)),
                  style: TextStyle(fontWeight: FontWeight.w800, color: p.accent),
                ),
              ]),
            ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text('Tidak ada yang belum lunas 🎉', style: TextStyle(color: p.muted)),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: items.length,
                  itemBuilder: (ctx, i) {
                    final x = items[i];
                    return ListTile(
                      leading: Avatar(x.namaTeman, size: 38),
                      title: Text(x.namaTeman,
                          style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                      subtitle: Text(
                        '${shortDate(x.tanggal)}${x.catatan.isEmpty ? '' : ' • ${x.catatan}'}',
                        style: TextStyle(color: p.muted, fontSize: 12),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(rupiah(x.nominal),
                              style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                          GestureDetector(
                            onTap: () async {
                              final ok = await showDialog<bool>(
                                context: ctx,
                                builder: (d) => AlertDialog(
                                  title: const Text('Tandai lunas?'),
                                  content: Text(
                                      '${x.namaTeman} • ${rupiah(x.nominal)}\n\nCatatan: saldo dompet tidak berubah otomatis. Catat pelunasan sebagai transaksi terpisah bila perlu.'),
                                  actions: [
                                    TextButton(
                                        onPressed: () => Navigator.pop(d, false),
                                        child: const Text('Batal')),
                                    TextButton(
                                        onPressed: () => Navigator.pop(d, true),
                                        child: const Text('Ya, Lunas')),
                                  ],
                                ),
                              );
                              if (ok == true) {
                                final msg = await s.markLunas(x);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx)
                                      .showSnackBar(SnackBar(content: Text(msg)));
                                }
                              }
                            },
                            child: Text('Tandai lunas',
                                style: TextStyle(
                                    color: p.accent, fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
