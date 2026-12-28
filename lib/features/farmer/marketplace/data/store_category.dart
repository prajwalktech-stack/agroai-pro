import 'package:flutter/material.dart';

enum StoreCategory {
  agricultural('Agri Stores', Icons.store_mall_directory_outlined),
  fertilizer('Fertilizers & Nutrition', Icons.eco_outlined),
  machinery('Tractors & Machinery', Icons.agriculture_outlined),
  seeds('Seeds & Saplings', Icons.grass_outlined),
  mandis('Wholesale Markets (Mandi)', Icons.storefront_outlined),
  veterinary('Veterinary Services', Icons.local_hospital_outlined),
  pesticides('Pesticides & Chemicals', Icons.bug_report_outlined),
  irrigation('Irrigation & Pumps', Icons.water_drop_outlined),
  organic('Organic Inputs', Icons.nature_people_outlined),
  dairy('Dairy & Livestock', Icons.local_drink_outlined),
  poultry('Poultry & Feed', Icons.egg_outlined),
  greenhouse('Greenhouse & Nursery', Icons.villa_outlined),
  tools('Farm Tools & Hardware', Icons.build_outlined),
  storage('Cold Storage & Warehouse', Icons.warehouse_outlined),
  testing('Soil & Water Testing', Icons.science_outlined),
  repair('Repair Services', Icons.construction_outlined),
  insurance('Finance & Insurance', Icons.account_balance_outlined);

  const StoreCategory(this.displayName, this.icon);
  final String displayName;
  final IconData icon;
}
