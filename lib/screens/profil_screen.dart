import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/glass_card.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  late final TextEditingController _name;
  late final TextEditingController _url;
  late final TextEditingController _token;
  final _budget = TextEditingController();
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    _name = TextEditingController(text: s.userName);
    _url = TextEditingController(text: s.webAppUrl);
    _token = TextEditingController(text: s.apiToken);
  }

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _token.dispose();
    _budget.dispose();
    super.dispose();
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Widget _title(Palette p, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: p.text)),
      );

  Widget _button(Palette p, String label, VoidCallback? onTap, {bool filled = true}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
        decoration: BoxDecoration(
          color: filled ? p.emerald : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: filled ? p.emerald : p.border),
        ),
        child: Text(label,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: filled ? Colors.white : p.text)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = Palette.of(context);
    final dark = p.isDark;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text('Profil & Pengaturan',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
          const SizedBox(height: 14),

          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title(p, 'Profil'),
              TextField(
                controller: _name,
                style: TextStyle(color: p.text),
                decoration: fieldDecoration(p, 'Nama', label: 'Nama panggilan'),
                onSubmitted: s.setUserName,
              ),
              const SizedBox(height: 10),
              _button(p, 'Simpan Nama', () {
                s.setUserName(_name.text);
                _toast('Nama disimpan.');
              }),
            ]),
          ),
          const SizedBox(height: 12),

          GlassCard(
            child: Row(children: [
              Icon(dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  color: dark ? p.gold : p.emerald),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Mode Gelap',
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
              ),
              Switch(value: dark, onChanged: s.setDark),
            ]),
          ),
          const SizedBox(height: 12),

          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title(p, 'Koneksi Google Sheets'),
              TextField(
                controller: _url,
                style: TextStyle(color: p.text, fontSize: 13),
                keyboardType: TextInputType.url,
                minLines: 1,
                maxLines: 3,
                decoration: fieldDecoration(p, 'https://script.google.com/macros/s/.../exec',
                    label: 'URL Web App Apps Script'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _token,
                style: TextStyle(color: p.text, fontSize: 13),
                decoration: fieldDecoration(p, 'Kosongkan bila tidak memakai token',
                    label: 'Token API (opsional)'),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: _button(p, _testing ? 'Menguji...' : 'Tes Koneksi', _testing
                      ? null
                      : () async {
                          setState(() => _testing = true);
                          final r = await s.testConnection(_url.text, _token.text);
                          if (!mounted) return;
                          setState(() => _testing = false);
                          _toast(r);
                        }, filled: false),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _button(p, 'Simpan & Sinkron', () async {
                    FocusScope.of(context).unfocus();
                    await s.saveConnection(_url.text, _token.text);
                    if (!mounted) return;
                    _toast(s.error ?? 'Pengaturan disimpan.');
                  }),
                ),
              ]),
              const SizedBox(height: 10),
              Text(
                s.isDemo
                    ? 'Status: mode demo (belum ada URL).'
                    : 'Status: terhubung${s.lastSync == null ? '' : ' • sinkron terakhir ${stampOf(s.lastSync!).substring(11, 16)}'}'
                      '${s.pendingCount > 0 ? ' • ${s.pendingCount} antrean belum terkirim' : ''}',
                style: TextStyle(fontSize: 12, color: p.muted),
              ),
            ]),
          ),
          const SizedBox(height: 12),

          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title(p, 'Budget ${monthLabel(s.month)}'),
              Text('Saat ini: ${rupiah(s.data.budget.total)}',
                  style: TextStyle(fontSize: 12, color: p.muted)),
              const SizedBox(height: 8),
              TextField(
                controller: _budget,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, RupiahInputFormatter()],
                style: TextStyle(color: p.text),
                decoration: fieldDecoration(p, '10.000.000', label: 'Total budget bulanan (Rp)'),
              ),
              const SizedBox(height: 10),
              _button(p, 'Ubah Budget', () async {
                final v = parseNominal(_budget.text);
                if (v <= 0) {
                  _toast('Masukkan nominal budget.');
                  return;
                }
                FocusScope.of(context).unfocus();
                final m = await s.setBudget(v);
                if (!mounted) return;
                _budget.clear();
                _toast(m);
              }),
            ]),
          ),
          const SizedBox(height: 12),

          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title(p, 'Data'),
              Row(children: [
                Expanded(child: _button(p, 'Sinkron Ulang', () => s.refresh(), filled: false)),
                const SizedBox(width: 10),
                Expanded(
                  child: _button(p, 'Hapus Cache', () async {
                    await s.clearCache();
                    if (!mounted) return;
                    _toast('Cache lokal dihapus.');
                    s.refresh();
                  }, filled: false),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text('Dompetku v1.0.0 • Google Sheets backend',
                style: TextStyle(fontSize: 11, color: p.muted)),
          ),
        ],
      ),
    );
  }
}
