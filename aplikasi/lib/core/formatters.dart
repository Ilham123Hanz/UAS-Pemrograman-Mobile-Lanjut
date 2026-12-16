// lib/core/formatters.dart
/// Format tanggal ke format Indonesia: "20 Mei 1998"
String formatTanggal(String? iso) {
  if (iso == null || iso.length < 10) return '-';
  try {
    final dt = DateTime.parse(iso.substring(0, 10));
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  } catch (_) {
    return '-';
  }
}

/// Format DateTime ke ISO date "YYYY-MM-DD"
String toIsoDate(DateTime dt) =>
    '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

/// Label jenis kelamin
String labelGender(String? g) {
  if (g == null) return '-';
  return g == 'male' ? 'Laki-laki' : g == 'female' ? 'Perempuan' : g;
}

/// Jika kosong/null tampilkan '-'
String orDash(String? s) => (s == null || s.isEmpty) ? '-' : s;