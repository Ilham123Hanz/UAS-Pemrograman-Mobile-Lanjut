import 'package:flutter/material.dart';

// ===== Palet BelanjaKu (biru + merah, mengikuti logo) =====
const brandBlue = Color(0xFF1170BE); // warna utama
const brandBlueDark = Color(0xFF0B5394);
const brandNavy = Color(0xFF072F57); // biru tua untuk latar splash
const brandRed = Color(0xFFC8192B); // warna aksen (tombol, penanda)
const brandRedDark = Color(0xFFA81322);

// ===== Alias lama (sementara) =====
// Kode rekan yang masih memakai nama lama tetap jalan dan ikut berwarna baru:
// alfaRed -> biru utama, alfaDarkRed -> biru tua, alfaBlue -> merah aksen.
// Boleh dihapus setelah semua kode memakai nama brand* di atas.
const alfaRed = brandBlue;
const alfaDarkRed = brandBlueDark;
const alfaBlue = brandRed;
