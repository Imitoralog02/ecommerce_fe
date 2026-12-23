import 'dart:typed_data';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_models.dart';
import '../../domain/entities/remote_return.dart';

class RemoteReturnRepository implements ReturnApiRepository {
  RemoteReturnRepository(this.api);
  final ApiClient api;
  @override
  Object get sessionIdentity => (api.userId, api.sessionVersion);
  ReturnStatus _status(dynamic value) =>
      ReturnStatus.values.firstWhere((s) => s.apiValue == value);
  RemoteReturn _request(dynamic value) {
    final d = asMap(value);
    final id = d['id'] as String;
    return RemoteReturn(
      id: id,
      orderId: d['orderId'] as String,
      reason: d['reason'] as String,
      solution: d['solution'] as String,
      note: d['note'] as String,
      status: _status(d['status']),
      maxRefundAmount: (d['maxRefundAmount'] as num).toDouble(),
      refundAmount: (d['refundAmount'] as num?)?.toDouble(),
      reference: d['resolutionReference'] as String?,
      createdAt: DateTime.parse(d['createdAt'] as String).toLocal(),
      items: asList(d['items']).map((raw) {
        final i = asMap(raw);
        return ReturnLine(
          productId: i['productId'] as String,
          title: i['title'] as String,
          size: i['selectedSize'] as String,
          color: i['selectedColor'] as String,
          quantity: (i['quantity'] as num).toInt(),
          targetSize: i['targetSize'] as String?,
        );
      }).toList(),
      images: asList(
        d['imageIds'],
      ).map((image) => 'return-image:$id/$image').toList(),
      events: asList(d['events']).map((raw) {
        final e = asMap(raw);
        return ReturnEvent(
          (e['sequence'] as num).toInt(),
          _status(e['status']),
          e['note'] as String,
          DateTime.parse(e['createdAt'] as String).toLocal(),
        );
      }).toList(),
    );
  }

  @override
  Future<ReturnEligibility> eligibility(String orderId) async {
    final d = asMap(
      await api.get('/returns/eligibility', query: {'orderId': orderId}),
    );
    return ReturnEligibility(
      d['eligible'] == true,
      d['message'] as String,
      d['deadline'] == null
          ? null
          : DateTime.parse(d['deadline'] as String).toLocal(),
      asList(d['items']).map((raw) {
        final i = asMap(raw);
        return ReturnOption(
          i['productId'] as String,
          i['selectedSize'] as String,
          i['selectedColor'] as String,
          (i['remainingQuantity'] as num).toInt(),
        );
      }).toList(),
    );
  }

  @override
  Future<ReturnPage> list(String orderId, {int page = 0}) async {
    final d = asMap(
      await api.get(
        '/returns',
        query: {'orderId': orderId, 'page': '$page', 'size': '20'},
      ),
    );
    return ReturnPage(
      asList(d['content']).map(_request).toList(),
      (d['page'] as num).toInt(),
      (d['totalPages'] as num).toInt(),
    );
  }

  @override
  Future<RemoteReturn> get(String id) async =>
      _request(await api.get('/returns/${Uri.encodeComponent(id)}'));
  @override
  Future<RemoteReturn> submit(
    ReturnSubmission submission,
    String requestKey,
  ) async {
    final ids = submission.images.map((image) {
      if (!RegExp(r'^media:[a-fA-F0-9-]{36}$').hasMatch(image)) {
        throw const ApiException(
          400,
          'Vui lòng tải ảnh minh chứng lên trước khi gửi.',
        );
      }
      return image.substring(6);
    }).toList();
    return _request(
      await api.post(
        '/returns',
        {
          'orderId': submission.orderId,
          'reason': submission.reason,
          'solution': submission.solution,
          'note': submission.note.trim(),
          'imageIds': ids,
          'items': submission.items
              .map(
                (i) => {
                  'productId': i.productId,
                  'selectedSize': i.size,
                  'selectedColor': i.color,
                  'quantity': i.quantity,
                  'targetSize': i.targetSize,
                },
              )
              .toList(),
        },
        headers: {'Idempotency-Key': requestKey},
      ),
    );
  }

  @override
  Future<RemoteReturn> cancel(String id) async => _request(
    await api.post('/returns/${Uri.encodeComponent(id)}/cancel', {}),
  );
  @override
  Future<Uint8List> readEvidence(
    String requestId,
    String imageId,
  ) => api.getImageBytes(
    '/returns/${Uri.encodeComponent(requestId)}/images/${Uri.encodeComponent(imageId)}',
  );
}
