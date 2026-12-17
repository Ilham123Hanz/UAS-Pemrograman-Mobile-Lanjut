// lib/core/shipping.dart

/// Aturan ongkir yang dipakai bersama oleh keranjang dan checkout,
/// supaya total yang tampil di kedua layar selalu sama.
const double kOngkirFlat = 15000;
const double kFreeOngkirMinimum = 200000;

/// Ongkir untuk pengiriman ke alamat.
/// Gratis jika subtotal lebih dari batas minimum.
double shippingFeeFor(double subtotal) {
  return subtotal > kFreeOngkirMinimum ? 0 : kOngkirFlat;
}
