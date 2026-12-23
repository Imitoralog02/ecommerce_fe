import 'package:flutter/material.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../cart/domain/entities/cart_item_entity.dart';
import '../../../orders/domain/entities/order_entity.dart';
import 'write_review_screen.dart';

Future<void> openOrderReview(
  BuildContext context,
  OrderEntity order, {
  bool chooseItem = false,
}) async {
  if (order.items.isEmpty) return;
  CartItemEntity? item = order.items.first;
  if (chooseItem && order.items.length > 1) {
    item = await showModalBottomSheet<CartItemEntity>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Chọn sản phẩm để đánh giá',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: order.items
                      .map(
                        (line) => ListTile(
                          title: Text(line.product.title),
                          subtitle: Text(
                            '${line.selectedSize} · ${line.selectedColor}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.pop(sheet, line),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  if (item == null || !context.mounted) return;
  await Navigator.push(
    context,
    AppRouter.page(
      builder: (_) => WriteReviewScreen(order: order, item: item!),
    ),
  );
}
