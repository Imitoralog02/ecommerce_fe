import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/media/di/media_picker_providers.dart';
import '../../../../core/media/di/media_providers.dart';
import '../../../../core/media/domain/media_picker_repository.dart';
import '../../../../core/media/presentation/media_reference_image.dart';
import '../../../../core/media/presentation/media_source_sheet.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_models.dart';
import '../../../../core/widgets/bottom_action_panel.dart';
import '../../data/remote_support_repository.dart';

String _requestId() {
  final random = Random.secure(), bytes = List<int>.filled(16, 0);
  for (var i = 0; i < 16; i++) {
    bytes[i] = random.nextInt(256);
  }
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

typedef _TicketKey = ({int page, Object session});
final _tickets = FutureProvider.autoDispose
    .family<Map<String, dynamic>, _TicketKey>((ref, key) {
      final repo = ref.watch(supportApiRepositoryProvider)!;
      if (repo.session != key.session) {
        throw const ApiException(401, 'Phiên đã thay đổi.');
      }
      return repo.list(key.page);
    }, retry: (_, _) => null);
typedef _DetailKey = ({String id, Object session});
final _ticket = FutureProvider.autoDispose
    .family<Map<String, dynamic>, _DetailKey>((ref, key) {
      final repo = ref.watch(supportApiRepositoryProvider)!;
      if (repo.session != key.session) {
        throw const ApiException(401, 'Phiên đã thay đổi.');
      }
      return repo.detail(key.id);
    }, retry: (_, _) => null);
typedef _PhotoKey = ({String id, String image, Object session});
final _photo = FutureProvider.autoDispose.family<Uint8List, _PhotoKey>((
  ref,
  key,
) {
  final repo = ref.watch(supportApiRepositoryProvider)!;
  if (repo.session != key.session) {
    throw const ApiException(401, 'Phiên đã thay đổi.');
  }
  return repo.photo(key.id, key.image);
}, retry: (_, _) => null);
Widget _failure(Object error, VoidCallback retry) => Padding(
  padding: const EdgeInsets.all(20),
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$error'),
      TextButton(onPressed: retry, child: const Text('Thử lại')),
    ],
  ),
);

class SupportTicketsScreen extends ConsumerWidget {
  const SupportTicketsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(mediaSessionProvider),
        repo = ref.watch(supportApiRepositoryProvider);
    if (!session.authenticated || repo == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hỗ trợ NÉORA')),
        body: const Center(
          child: Text('Vui lòng đăng nhập để xem yêu cầu hỗ trợ.'),
        ),
      );
    }
    return _SupportList(key: ValueKey(repo.session), session: repo.session);
  }
}

class _SupportList extends ConsumerStatefulWidget {
  const _SupportList({super.key, required this.session});
  final Object session;
  @override
  ConsumerState<_SupportList> createState() => _SupportListState();
}

class _SupportListState extends ConsumerState<_SupportList> {
  int page = 0;
  @override
  Widget build(BuildContext context) {
    final key = (page: page, session: widget.session),
        state = ref.watch(_tickets((page: page, session: widget.session)));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yêu cầu hỗ trợ'),
        actions: [
          IconButton(
            onPressed: () => ref.invalidate(_tickets(key)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            _failure(error, () => ref.invalidate(_tickets(key))),
        data: (data) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (asList(data['content']).isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Bạn chưa có yêu cầu hỗ trợ.'),
              ),
            ...asList(data['content']).map((raw) {
              final ticket = asMap(raw);
              return Card(
                child: ListTile(
                  title: Text(ticket['subject'] as String),
                  subtitle: Text('${ticket['status']} · ${ticket['topic']}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _SupportSessionGate(
                        session: widget.session,
                        child: _TicketThread(
                          id: ticket['id'] as String,
                          session: widget.session,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: page == 0 ? null : () => setState(() => page--),
                  child: const Text('Trang trước'),
                ),
                Text('Trang ${page + 1}', textAlign: TextAlign.center),
                TextButton(
                  onPressed: page + 1 >= (data['totalPages'] as int)
                      ? null
                      : () => setState(() => page++),
                  child: const Text('Trang sau'),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionPanel(
        child: FilledButton.icon(
          onPressed: () async {
            final created = await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => _SupportSessionGate(
                  session: widget.session,
                  child: _NewTicket(session: widget.session),
                ),
              ),
            );
            if (created == true) ref.invalidate(_tickets);
          },
          icon: const Icon(Icons.add),
          label: const Text('Tạo yêu cầu hỗ trợ'),
        ),
      ),
    );
  }
}

class _SupportSessionGate extends ConsumerWidget {
  const _SupportSessionGate({required this.session, required this.child});
  final Object session;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(mediaSessionProvider);
    return ref.watch(supportApiRepositoryProvider)?.session == session
        ? child
        : Scaffold(
            appBar: AppBar(title: const Text('Hỗ trợ')),
            body: const Center(
              child: Text(
                'Phiên đăng nhập đã thay đổi. Vui lòng mở lại yêu cầu.',
              ),
            ),
          );
  }
}

class _TicketThread extends ConsumerStatefulWidget {
  const _TicketThread({required this.id, required this.session});
  final String id;
  final Object session;
  @override
  ConsumerState<_TicketThread> createState() => _TicketThreadState();
}

class _TicketThreadState extends ConsumerState<_TicketThread> {
  final message = TextEditingController();
  final keys = <String, String>{};
  bool busy = false;
  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (busy || message.text.trim().isEmpty) return;
    final repo = ref.read(supportApiRepositoryProvider)!;
    if (repo.session != widget.session) return;
    final body = message.text.trim();
    setState(() => busy = true);
    try {
      await repo.reply(widget.id, body, keys.putIfAbsent(body, _requestId));
      if (mounted) {
        message.clear();
        ref.invalidate(_ticket((id: widget.id, session: widget.session)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final key = (id: widget.id, session: widget.session),
        state = ref.watch(_ticket((id: widget.id, session: widget.session)));
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Chi tiết hỗ trợ'),
          actions: [
            IconButton(
              onPressed: busy ? null : () => ref.invalidate(_ticket(key)),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: state.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) =>
              _failure(error, () => ref.invalidate(_ticket(key))),
          data: (data) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                data['subject'] as String,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text('${data['status']} · ${data['topic']}'),
              ...asList(data['messages']).map((raw) {
                final item = asMap(raw);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['actor_type'] == 'ADMIN' ? 'NÉORA' : 'Bạn',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(item['body'] as String),
                      ],
                    ),
                  ),
                );
              }),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: asList(data['imageIds']).map((image) {
                  final photoKey = (
                    id: widget.id,
                    image: image as String,
                    session: widget.session,
                  );
                  return ref
                      .watch(_photo(photoKey))
                      .when(
                        data: (bytes) => Image.memory(
                          bytes,
                          width: 120,
                          height: 120,
                          fit: BoxFit.cover,
                        ),
                        loading: () => const SizedBox(
                          width: 120,
                          height: 120,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (error, _) => TextButton(
                          onPressed: () => ref.invalidate(_photo(photoKey)),
                          child: const Text('Tải lại ảnh'),
                        ),
                      );
                }).toList(),
              ),
            ],
          ),
        ),
        bottomNavigationBar: BottomActionPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: message,
                enabled: !busy,
                maxLength: 4000,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Nhắn thêm cho NÉORA',
                ),
              ),
              FilledButton(
                onPressed: busy ? null : send,
                child: Text(busy ? 'Đang gửi…' : 'Gửi tin nhắn'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewTicket extends ConsumerStatefulWidget {
  const _NewTicket({required this.session});
  final Object session;
  @override
  ConsumerState<_NewTicket> createState() => _NewTicketState();
}

class _NewTicketState extends ConsumerState<_NewTicket> {
  final subject = TextEditingController(),
      message = TextEditingController(),
      order = TextEditingController();
  final images = <String>[], keys = <String, String>{};
  String topic = 'OTHER';
  bool busy = false;
  @override
  void dispose() {
    subject.dispose();
    message.dispose();
    order.dispose();
    super.dispose();
  }

  void sessionCheck() {
    if (ref.read(supportApiRepositoryProvider)?.session != widget.session) {
      throw const ApiException(401, 'Phiên đăng nhập đã thay đổi.');
    }
  }

  Future<void> attach() async {
    if (busy || images.length >= 5) return;
    try {
      sessionCheck();
      final source = await showMediaSourceSheet(context);
      if (source == null || !mounted) return;
      setState(() => busy = true);
      final image = await ref
          .read(mediaPickerRepositoryProvider)
          .pickImage(MediaPickerPurpose.attachment, source: source);
      sessionCheck();
      if (mounted && image != null && !images.contains(image)) {
        setState(() => images.add(image));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    if (busy) return;
    try {
      sessionCheck();
      if (subject.text.trim().isEmpty || message.text.trim().isEmpty) {
        throw const ApiException(400, 'Nhập tiêu đề và nội dung hỗ trợ.');
      }
      final input = <String, Object?>{
        'orderId': order.text.trim().isEmpty ? null : order.text.trim(),
        'subject': subject.text.trim(),
        'topic': topic,
        'message': message.text.trim(),
        'imageIds': images.map((image) {
          if (!RegExp(r'^media:[a-fA-F0-9-]{36}$').hasMatch(image)) {
            throw const ApiException(400, 'Cần ảnh đã upload của tài khoản.');
          }
          return image.substring(6);
        }).toList(),
      };
      setState(() => busy = true);
      await ref
          .read(supportApiRepositoryProvider)!
          .create(input, keys.putIfAbsent(jsonEncode(input), _requestId));
      sessionCheck();
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Tạo yêu cầu hỗ trợ')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: subject,
            enabled: !busy,
            maxLength: 200,
            decoration: const InputDecoration(labelText: 'Tiêu đề'),
          ),
          DropdownButtonFormField<String>(
            initialValue: topic,
            decoration: const InputDecoration(labelText: 'Chủ đề'),
            items: const ['RETURN', 'SHIPPING', 'PAYMENT', 'PRODUCT', 'OTHER']
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: busy ? null : (value) => setState(() => topic = value!),
          ),
          TextField(
            controller: order,
            enabled: !busy,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Mã đơn của bạn (không bắt buộc)',
            ),
          ),
          TextField(
            controller: message,
            enabled: !busy,
            maxLength: 4000,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(labelText: 'Nội dung cần hỗ trợ'),
          ),
          const Text(
            'Ảnh đính kèm chỉ được lưu cho yêu cầu hỗ trợ và nhân viên xử lý. Tối đa 5 ảnh.',
          ),
          Wrap(
            spacing: 8,
            children: images
                .map(
                  (image) => SizedBox(
                    width: 90,
                    child: Column(
                      children: [
                        SizedBox(height: 90, child: MediaReferenceImage(image)),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => setState(() => images.remove(image)),
                          child: const Text('Gỡ ảnh'),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          OutlinedButton.icon(
            onPressed: busy || images.length >= 5 ? null : attach,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('Thêm ảnh minh chứng'),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionPanel(
        child: FilledButton(
          onPressed: busy ? null : submit,
          child: Text(busy ? 'Đang xử lý…' : 'Gửi yêu cầu hỗ trợ'),
        ),
      ),
    ),
  );
}
