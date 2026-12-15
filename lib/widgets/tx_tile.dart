import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

IconData iconForTx(TxItem t) {
  if (t.tipe == 'Tip') return Icons.star_rounded;
  if (t.tipe == 'Hutang') return Icons.south_west_rounded;
  if (t.tipe == 'Piutang') return Icons.north_east_rounded;
  switch (t.kategori) {
    case 'Kuliner':
      return Icons.restaurant_rounded;
    case 'Transportasi':
      return Icons.local_gas_station_rounded;
    case 'Belanja':
      return Icons.shopping_cart_rounded;
    default:
      return Icons.receipt_long_rounded;
  }
}

class TxTile extends StatelessWidget {
  final TxItem tx;
  final bool showDate;
  const TxTile({super.key, required this.tx, this.showDate = false});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final isTip = tx.tipe == 'Tip';
    final isHutang = tx.tipe == 'Hutang';
    final amountColor = isTip ? p.gold : (isHutang ? p.accent : p.text);
    final title = tx.catatan.isNotEmpty ? tx.catatan : tx.kategori;
    final parts = <String>[
      if (tx.tipe == 'Hutang' || tx.tipe == 'Piutang') '${tx.tipe} ${tx.namaTeman}'
      else tx.kategori,
      tx.sumberDana,
      if (showDate) shortDate(tx.tanggal),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: (isTip ? p.gold : p.emerald).withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(iconForTx(tx), size: 20, color: isTip ? p.gold : p.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
                const SizedBox(height: 2),
                Text(parts.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: p.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            rupiah(tx.nominal, plus: tx.isIncome),
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: amountColor),
          ),
        ],
      ),
    );
  }
}
