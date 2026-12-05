import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'models/ledger_models.dart';

abstract final class BackupService {
  static String buildTransactionsCsv({
    required List<LedgerTx> transactions,
    required Map<String, Wallet> walletMap,
    required Map<String, CategoryItem> categoryMap,
  }) {
    final lines = <String>[
      'Tanggal,Tipe,Kategori,Dompet Asal,Dompet Tujuan,Nominal (IDR),Biaya Admin (IDR),Catatan',
    ];

    for (final tx in transactions) {
      if (tx.isDeleted) continue;
      final dt = DateTime.fromMillisecondsSinceEpoch(tx.occurredAt);
      final iso = '${dt.year.toString().padLeft(4, '0')}-'
          '${dt.month.toString().padLeft(2, '0')}-'
          '${dt.day.toString().padLeft(2, '0')} '
          '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}';
      final catName = tx.txType == TxType.transfer
          ? 'Transfer'
          : (categoryMap[tx.categoryId ?? '']?.name ?? 'Tanpa kategori');
      final srcWallet = walletMap[tx.walletId]?.name ?? tx.walletId;
      final dstWallet = tx.targetWalletId == null
          ? ''
          : (walletMap[tx.targetWalletId!]?.name ?? tx.targetWalletId!);

      lines.add(
        [
          _csvCell(iso),
          _csvCell(tx.txType.label),
          _csvCell(catName),
          _csvCell(srcWallet),
          _csvCell(dstWallet),
          tx.amount.toString(),
          tx.feeAmount.toString(),
          _csvCell(tx.note),
        ].join(','),
      );
    }

    return lines.join('\n');
  }

  static String encodeBackupJson(Map<String, Object?> payload) {
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static Map<String, Object?> decodeBackupJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      throw const FormatException(
        'Berkas JSON tidak memiliki objek cadangan yang valid.',
      );
    }
    final map = Map<String, Object?>.from(decoded);
    if (!map.containsKey('wallets') && !map.containsKey('transactions')) {
      throw const FormatException(
        'Berkas JSON bukan cadangan Dompetku yang dikenali.',
      );
    }
    return map;
  }

  static Future<File> shareCsvContent(String csvContent, String suffix) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'dompetku_transaksi_$suffix.csv'));
    await file.writeAsString(csvContent, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'Ekspor Transaksi Dompetku ($suffix)',
      ),
    );
    return file;
  }

  static Future<File> shareJsonContent(
    String jsonContent,
    String suffix,
  ) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'dompetku_cadangan_$suffix.json'));
    await file.writeAsString(jsonContent, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'Cadangan Lengkap Dompetku ($suffix)',
      ),
    );
    return file;
  }

  static Future<String?> pickJsonContent() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Pilih berkas cadangan JSON Dompetku',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    return utf8.decode(bytes);
  }

  static String _csvCell(String value) {
    final sanitized = value.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
    if (sanitized.contains(',') || sanitized.contains('"')) {
      final escaped = sanitized.replaceAll('"', '""');
      return '"$escaped"';
    }
    return sanitized;
  }
}
