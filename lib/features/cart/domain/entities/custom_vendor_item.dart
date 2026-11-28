import 'package:w51/core/utils/json_helpers.dart';
import 'package:w51/features/vendors/domain/entities/vendor_detail.dart';

/// Satu vendor yang dipilih untuk Custom Order.
class CustomVendorItem {
  const CustomVendorItem({
    required this.vendorId,
    required this.name,
    required this.category,
    required this.location,
    required this.price,
  });

  factory CustomVendorItem.fromVendorDetail(VendorDetail d) => CustomVendorItem(
        vendorId: d.id,
        name: d.name,
        category: d.category,
        location: d.location,
        price: d.price,
      );

  factory CustomVendorItem.fromJson(Map<String, dynamic> json) =>
      CustomVendorItem(
        vendorId: '${json['id'] ?? json['vendor_id'] ?? ''}',
        name: jsonString(json['name']) ?? '',
        category: jsonNameOf(json['category']) ?? '',
        location: jsonString(json['city'] ?? json['address']) ?? '',
        price: jsonInt(json['price']) ?? 0,
      );

  final String vendorId;
  final String name;
  final String category;
  final String location;
  final int price;
}
