import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Datos ficticios de inventario para dar realismo a la fachada.
class FakeProduct {
  final String sku;
  final String name;
  final String category;
  final int stock;
  final int minStock;
  final double price;
  final IconData icon;

  const FakeProduct({
    required this.sku,
    required this.name,
    required this.category,
    required this.stock,
    required this.minStock,
    required this.price,
    required this.icon,
  });

  bool get isLow => stock <= minStock;

  Color get statusColor =>
      stock == 0 ? AppColors.red : (isLow ? AppColors.amber : AppColors.green);

  String get statusLabel =>
      stock == 0 ? 'Agotado' : (isLow ? 'Stock bajo' : 'Disponible');
}

const List<FakeProduct> kProducts = [
  FakeProduct(
    sku: 'MTR-0192',
    name: 'Motor DC 12V',
    category: 'Electrónica',
    stock: 142,
    minStock: 40,
    price: 18.90,
    icon: Icons.settings_input_component,
  ),
  FakeProduct(
    sku: 'CBL-4420',
    name: 'Cable UTP Cat6 (m)',
    category: 'Redes',
    stock: 28,
    minStock: 50,
    price: 0.75,
    icon: Icons.cable,
  ),
  FakeProduct(
    sku: 'SNS-7781',
    name: 'Sensor PIR',
    category: 'Electrónica',
    stock: 0,
    minStock: 15,
    price: 3.40,
    icon: Icons.sensors,
  ),
  FakeProduct(
    sku: 'PAN-0031',
    name: 'Panel LED 60x60',
    category: 'Iluminación',
    stock: 76,
    minStock: 20,
    price: 24.50,
    icon: Icons.light,
  ),
  FakeProduct(
    sku: 'BAT-1150',
    name: 'Batería Li-ion 18650',
    category: 'Energía',
    stock: 310,
    minStock: 100,
    price: 4.10,
    icon: Icons.battery_charging_full,
  ),
  FakeProduct(
    sku: 'RTR-9902',
    name: 'Router AC1200',
    category: 'Redes',
    stock: 12,
    minStock: 10,
    price: 42.00,
    icon: Icons.router,
  ),
  FakeProduct(
    sku: 'TLS-3345',
    name: 'Caja herramientas 24pz',
    category: 'Herramientas',
    stock: 54,
    minStock: 15,
    price: 31.75,
    icon: Icons.handyman,
  ),
  FakeProduct(
    sku: 'FLT-6620',
    name: 'Filtro HEPA H13',
    category: 'Climatización',
    stock: 9,
    minStock: 12,
    price: 14.20,
    icon: Icons.air,
  ),
  FakeProduct(
    sku: 'CAM-5509',
    name: 'Cámara IP 1080p',
    category: 'Seguridad',
    stock: 88,
    minStock: 30,
    price: 27.90,
    icon: Icons.videocam,
  ),
  FakeProduct(
    sku: 'FSE-2201',
    name: 'Fusible 10A (pack)',
    category: 'Electrónica',
    stock: 420,
    minStock: 150,
    price: 1.20,
    icon: Icons.bolt,
  ),
  FakeProduct(
    sku: 'HDD-7012',
    name: 'Disco SSD 480GB',
    category: 'Informática',
    stock: 33,
    minStock: 20,
    price: 38.60,
    icon: Icons.storage,
  ),
  FakeProduct(
    sku: 'VLV-8830',
    name: 'Válvula solenoide',
    category: 'Hidráulica',
    stock: 5,
    minStock: 8,
    price: 11.95,
    icon: Icons.water_drop,
  ),
];

List<FakeProduct> get kLowStock => kProducts.where((p) => p.isLow).toList();

double get kTotalValue =>
    kProducts.fold(0.0, (sum, p) => sum + p.stock * p.price);

int get kTotalUnits => kProducts.fold(0, (sum, p) => sum + p.stock);
