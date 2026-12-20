import 'package:intl/intl.dart';
import 'dart:convert';
import '../../../home/domain/entities/product_entity.dart';

class CartItemEntity {
  final String? serverId;
  final ProductEntity product;
  final String selectedSize;
  final String selectedColor;
  final int quantity;
  final int revision;
  final bool available;

  const CartItemEntity({
    this.serverId,
    required this.product,
    required this.selectedSize,
    this.selectedColor = 'Trắng kem',
    this.quantity = 1,
    this.revision = 0,
    this.available = true,
  });

  double get totalPrice => product.price * quantity;
  String get selectionKey =>
      jsonEncode([product.id, selectedSize, selectedColor]);

  String get formattedTotalPrice {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return '${formatter.format(totalPrice.toInt())}₫';
  }

  CartItemEntity copyWith({
    String? serverId,
    ProductEntity? product,
    String? selectedSize,
    String? selectedColor,
    int? quantity,
    int? revision,
    bool? available,
  }) {
    return CartItemEntity(
      serverId: serverId ?? this.serverId,
      product: product ?? this.product,
      selectedSize: selectedSize ?? this.selectedSize,
      selectedColor: selectedColor ?? this.selectedColor,
      quantity: quantity ?? this.quantity,
      revision: revision ?? this.revision,
      available: available ?? this.available,
    );
  }
}
