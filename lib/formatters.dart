import 'models/ledger_models.dart';

abstract final class LedgerFormat {
  static const List<String> _monthsFull = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _daysFull = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static String rupiah(
    int amount, {
    CurrencyFormatPref pref = CurrencyFormatPref.idrSymbol,
    bool masked = false,
    bool showPlus = false,
  }) {
    if (masked) {
      return '${pref.prefix}••••••';
    }
    final isNeg = amount < 0;
    final absVal = amount.abs();
    final digits = absVal.toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buf.write('.');
      }
      buf.write(digits[i]);
    }
    final sign = isNeg ? '-' : (showPlus && amount > 0 ? '+' : '');
    return '$sign${pref.prefix}$buf';
  }

  static String digitsDots(int amount) {
    final absVal = amount.abs();
    final digits = absVal.toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buf.write('.');
      }
      buf.write(digits[i]);
    }
    return amount < 0 ? '-$buf' : buf.toString();
  }

  static int parseDigitsToInt(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return 0;
    return int.tryParse(cleaned) ?? 0;
  }

  static String yearMonthLabel(String ym) {
    final parts = ym.split('-');
    if (parts.length != 2) return ym;
    final year = int.tryParse(parts[0]) ?? 2026;
    final month = (int.tryParse(parts[1]) ?? 1).clamp(1, 12);
    return '${_monthsFull[month - 1]} $year';
  }

  static String shortMonthLabel(String ym) {
    final parts = ym.split('-');
    if (parts.length != 2) return ym;
    final month = (int.tryParse(parts[1]) ?? 1).clamp(1, 12);
    return _monthsShort[month - 1];
  }

  static String previousYearMonth(String ym) {
    final parts = ym.split('-');
    final year = int.tryParse(parts[0]) ?? 2026;
    final month = int.tryParse(parts[1]) ?? 1;
    if (month <= 1) {
      return '${year - 1}-12';
    }
    return '$year-${(month - 1).toString().padLeft(2, '0')}';
  }

  static String nextYearMonth(String ym) {
    final parts = ym.split('-');
    final year = int.tryParse(parts[0]) ?? 2026;
    final month = int.tryParse(parts[1]) ?? 1;
    if (month >= 12) {
      return '${year + 1}-01';
    }
    return '$year-${(month + 1).toString().padLeft(2, '0')}';
  }

  static String dayGroupHeader(int epochMs, {DateTime? nowOverride}) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMs);
    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    final datePart = '${dt.day} ${_monthsShort[dt.month - 1]} ${dt.year}';
    if (diff == 0) return 'Hari Ini, $datePart';
    if (diff == 1) return 'Kemarin, $datePart';
    final dayName = _daysFull[(dt.weekday - 1).clamp(0, 6)];
    return '$dayName, $datePart';
  }

  static String shortDateTime(int epochMs) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMs);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${_monthsShort[dt.month - 1]} ${dt.year}, $hh:$mm';
  }

  static String timeOnly(int epochMs) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMs);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String percentTenthsLabel(int tenths) {
    final whole = tenths ~/ 10;
    final rem = tenths % 10;
    if (rem == 0) return '$whole%';
    return '$whole,$rem%';
  }
}
