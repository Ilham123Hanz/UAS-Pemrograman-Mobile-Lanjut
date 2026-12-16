const _bulan = [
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

/// '2006-09-21' -> '21 September 2006'
String formatTanggal(String? iso) {
  if (iso == null || iso.isEmpty) return '-';
  final d = DateTime.tryParse(iso.length >= 10 ? iso.substring(0, 10) : iso);
  if (d == null) return iso;
  return '${d.day} ${_bulan[d.month - 1]} ${d.year}';
}

/// DateTime -> '2006-09-21' (format yang dikirim ke API)
String toIsoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String labelGender(String? g) {
  switch (g) {
    case 'male':
      return 'Laki-laki';
    case 'female':
      return 'Perempuan';
    default:
      return '-';
  }
}

String orDash(String? s) => (s == null || s.trim().isEmpty) ? '-' : s;
