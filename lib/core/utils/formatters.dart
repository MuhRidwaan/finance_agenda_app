import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Format angka ke Rupiah: Rp 5.000.000
String formatRupiah(double amount) {
  final formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  return formatter.format(amount.abs());
}

/// Format DateTime ke string Indonesia: "15 Jan 2025"
String formatTanggal(DateTime date) {
  return DateFormat('d MMM yyyy', 'id_ID').format(date);
}

/// Peta nama icon API → IconData Flutter.
IconData iconFromString(String name) {
  const map = <String, IconData>{
    'briefcase': Icons.work_outline,
    'utensils': Icons.restaurant_outlined,
    'shopping-cart': Icons.shopping_cart_outlined,
    'tv': Icons.tv_outlined,
    'laptop': Icons.laptop_outlined,
    'code': Icons.code,
    'car': Icons.directions_car_outlined,
    'home': Icons.home_outlined,
    'heart': Icons.favorite_outline,
    'book': Icons.book_outlined,
    'gift': Icons.card_giftcard_outlined,
    'coffee': Icons.coffee_outlined,
    'plane': Icons.flight_outlined,
    'tag': Icons.label_outline,
  };
  return map[name] ?? Icons.label_outline;
}
