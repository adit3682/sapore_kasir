import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/format.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/sapore_theme.dart';
import '../orders/order_edit_repository.dart';
import '../orders/order_models.dart';
import '../orders/orders_providers.dart';
import '../orders/orders_repository.dart';
import '../orders/payment_method.dart';
import '../orders/pending_queue.dart';
import '../printing/printer_controller.dart';
import '../printing/printer_prefs.dart';
import '../tables/table_picker.dart';
import '../tables/tables_repository.dart';
import 'cart.dart';
import 'checkout_edit.dart';

enum _Stage { details, pay, saved, done }

/// Alur: detail pesanan -> (server hitung total) -> pembayaran -> selesai.
/// Dua jalur dari detail pesanan:
///  - "Lanjut ke Pembayaran": order dibuat lalu dibayar (keluar dari layar bayar = order di-void).
///  - "Simpan Order": order disimpan belum dibayar (meja terisi, dapur menerima sesuai pengaturan); dibayar nanti dari Riwayat > Open.
/// Mode ubah: dibuka dari detail order tersimpan; isi order diganti (tambah/kurangi pesanan, pindah meja) tanpa membuat order baru.
/// Meja dipilih dari daftar server bila manajemen meja aktif; bila tidak, nomor meja diketik.
class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});
  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  String _uuid = const Uuid().v4();
  String? _existingUuid; // order yang sudah ada di server (diubah, atau sudah disimpan di sesi ini)
  bool _voidOnBack = false; // true hanya bila order dibuat lewat jalur bayar di sesi ini
  bool _savedOnce = false;
  _Stage _stage = _Stage.details;
  String _orderType = 'dine_in';
  final _table = TextEditingController();
  final _notes = TextEditingController();
  final _cash = TextEditingController();
  int? _tableId; // meja terpilih (manajemen meja aktif)
  PaymentMethod _method = PaymentMethod.cash;
  OrderDto? _order; // order di server; null di tahap pay = mode offline
  OrderDto? _paid;
  bool _queued = false;
  bool _offlineOffer = false;
  bool _busy = false;
  String? _error;

  int get _received => int.tryParse(_cash.text) ?? 0;
  bool get _editing => _existingUuid != null;

  @override
  void initState() {
    super.initState();
    final edit = ref.read(checkoutEditProvider);
    if (edit != null) {
      _existingUuid = edit.uuid;
      _uuid = edit.uuid;
      _orderType = edit.orderType;
      _tableId = edit.tableId;
      _table.text = edit.tableLabel;
      // dikosongkan sesudah frame pertama agar checkout berikutnya tidak ikut mode ubah
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(checkoutEditProvider.notifier).state = null;
      });
    }
  }

  @override
  void dispose() {
    _table.dispose();
    _notes.dispose();
    _cash.dispose();
    super.dispose();
  }

  OrderDraft _draft() => OrderDraft(
        uuid: _uuid,
        orderType: _orderType,
        tableLabel: _table.text.trim(),
        notes: _notes.text.trim(),
        diningTableId: _orderType == 'dine_in' ? _tableId : null,
        items: [
          for (final l in ref.read(cartProvider).lines) {'type': l.item.type, 'id': l.item.id, 'qty': l.qty},
        ],
      );

  Map<String, dynamic> _payMap() => {
        'method': _method.code,
        if (_method == PaymentMethod.cash) 'amount_paid': _received,
      };

  /// Membuat order baru, atau mengganti isi order yang sudah ada.
  Future<OrderDto> _upsert() {
    final draft = _draft();
    if (_existingUuid == null) return ref.read(ordersRepositoryProvider).create(draft);

    final tablesOn = ref.read(tablesProvider).valueOrNull?.enabled ?? false;
    return ref.read(orderEditRepositoryProvider).update(_existingUuid!, {
      'order_type': _orderType,
      if (!tablesOn && draft.tableLabel.isNotEmpty) 'table_label': draft.tableLabel,
      if (tablesOn) 'dining_table_id': draft.diningTableId, // kunci selalu dikirim: pilih, pindah, atau lepas meja
      'items': draft.items,
    });
  }

  Future<void> _toPayment() async {
    setState(() {
      _busy = true;
      _error = null;
      _offlineOffer = false;
    });
    try {
      final wasNew = _existingUuid == null;
      final order = await _upsert();
      if (wasNew) {
        _existingUuid = order.uuid;
        _voidOnBack = true; // dibuat lewat jalur bayar: keluar dari layar bayar = void
      }
      if (mounted) setState(() { _order = order; _stage = _Stage.pay; });
    } on ApiException catch (e) {
      ref.invalidate(tablesProvider); // mis. meja ternyata sudah dipakai kasir lain: muat ulang daftar meja
      if (mounted) setState(() { _error = e.message; _offlineOffer = e.network && !_editing; });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Simpan order tanpa membayar. Tanpa koneksi (order baru): masuk antrean offline dan dibuat di server saat tersinkron.
  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final order = await _upsert();
      _existingUuid = order.uuid;
      _voidOnBack = false; // sengaja disimpan: tidak di-void saat kembali
      _savedOnce = true;
      ref.read(cartProvider.notifier).clear();
      ref.invalidate(tablesProvider);
      ref.invalidate(orderListProvider);
      ref.invalidate(openOrdersCountProvider);
      if (mounted) setState(() { _order = order; _queued = false; _stage = _Stage.saved; });
    } on ApiException catch (e) {
      if (e.network && !_editing) {
        await ref.read(pendingQueueProvider.notifier).enqueue(_draft().toJson()); // tanpa "pay": dibuat sebagai order Open
        ref.read(cartProvider.notifier).clear();
        if (mounted) setState(() { _order = null; _queued = true; _savedOnce = true; _stage = _Stage.saved; });
      } else {
        ref.invalidate(tablesProvider);
        if (mounted) setState(() => _error = e.network ? 'Mengubah pesanan butuh koneksi ke server.' : e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final order = _order;
    try {
      if (order == null) {
        await _enqueue();
        return;
      }
      final paid = await ref
          .read(ordersRepositoryProvider)
          .pay(order.uuid, _method.code, _method == PaymentMethod.cash ? _received : null);
      ref.read(cartProvider.notifier).clear();
      ref.invalidate(orderListProvider);
      ref.invalidate(openOrdersCountProvider);
      if (mounted) setState(() { _paid = paid; _stage = _Stage.done; });
      _autoPrint(paid.uuid);
    } on ApiException catch (e) {
      if (e.network) {
        await _enqueue(); // order sudah ada di server; kirim ulang idempoten lewat antrean
      } else if (mounted) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Pengaturan Printer > "Cetak struk otomatis setelah pembayaran". Gagal mencetak tidak menahan kasir: hanya memberi tahu.
  void _autoPrint(String orderUuid) {
    if (!ref.read(printerPrefsProvider).autoPrint || !ref.read(printerControllerProvider).isSet) return;
    unawaited(ref.read(printerControllerProvider.notifier).printOrderReceipt(orderUuid).then((err) {
      if (err != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Cetak otomatis gagal: $err')));
      }
    }));
  }

  Future<void> _enqueue() async {
    final payload = _draft().toJson(pay: _payMap());
    await ref.read(pendingQueueProvider.notifier).enqueue(payload);
    ref.read(cartProvider.notifier).clear();
    if (mounted) setState(() { _queued = true; _stage = _Stage.done; });
  }

  /// Kembali dari layar pembayaran. Order yang dibuat lewat jalur bayar di-void; order tersimpan/diubah tetap ada.
  Future<void> _cancelOrder() async {
    final order = _order;
    if (_voidOnBack) {
      if (order != null) {
        try {
          await ref.read(ordersRepositoryProvider).voidOrder(order.uuid);
        } on ApiException catch (_) {/* gagal void: order Open tersisa, bisa di-void dari Riwayat */}
      }
      ref.invalidate(tablesProvider); // meja yang tadi dipakai kosong lagi
      ref.invalidate(openOrdersCountProvider);
      if (!mounted) return;
      setState(() {
        _order = null;
        _existingUuid = null;
        _voidOnBack = false;
        _error = null;
        _offlineOffer = false;
        _cash.clear();
        _stage = _Stage.details;
        _uuid = const Uuid().v4(); // uuid lama sudah terpakai
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _error = null;
      _cash.clear();
      _stage = _savedOnce ? _Stage.saved : _Stage.details;
    });
  }

  Future<void> _confirmBack() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Batalkan pembayaran?'),
        content: Text(_voidOnBack
            ? (_order == null ? 'Kembali ke detail pesanan.' : 'Order yang sudah dibuat akan di-void.')
            : 'Kembali. Order tetap tersimpan dan bisa dibayar nanti dari Riwayat > Open.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Tidak')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ya')),
        ],
      ),
    );
    if (ok == true) await _cancelOrder();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _stage != _Stage.pay,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmBack();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(switch (_stage) {
          _Stage.details => _editing ? 'Ubah Pesanan' : 'Detail Pesanan',
          _Stage.pay => 'Pembayaran',
          _Stage.saved => 'Order Tersimpan',
          _Stage.done => 'Selesai',
        })),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: switch (_stage) {
            _Stage.details => _details(),
            _Stage.pay => _payment(),
            _Stage.saved => _savedView(),
            _Stage.done => _done(),
          },
        ),
      ),
    );
  }

  List<Widget> _errorBox() => [
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
      ];

  Widget _spinner() => const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white));

  List<Widget> _details() {
    final cart = ref.watch(cartProvider);
    final tablesAsync = ref.watch(tablesProvider);
    final tables = tablesAsync.valueOrNull;
    final tablesOn = tables?.enabled ?? false;
    final needTable = tablesOn && (tables?.required ?? false) && _orderType == 'dine_in';
    final blocked = _busy || cart.isEmpty || (needTable && _tableId == null);

    return [
      if (_editing)
        Container(
          padding: const EdgeInsets.all(10),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: SaporeColors.warmCream, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFE3DDD2))),
          child: const Text('Mengubah order yang sudah tersimpan. Tambah atau kurangi menu di layar kasir, lalu simpan perubahan.',
              style: TextStyle(fontSize: 12)),
        ),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'dine_in', label: Text('Dine In'), icon: Icon(Icons.restaurant)),
          ButtonSegment(value: 'take_away', label: Text('Take Away'), icon: Icon(Icons.takeout_dining)),
        ],
        selected: {_orderType},
        onSelectionChanged: (s) => setState(() => _orderType = s.first),
      ),
      const SizedBox(height: 12),
      // Meja: daftar dari server (otomatis) bila manajemen meja aktif; ketik manual hanya bila fitur mati atau server tak terjangkau.
      if (tablesAsync.isLoading && tables == null)
        const LinearProgressIndicator()
      else if (tablesOn) ...[
        if (_orderType == 'dine_in') TablePicker(selectedId: _tableId, onChanged: (v) => setState(() => _tableId = v)),
      ] else
        TextField(controller: _table, decoration: const InputDecoration(labelText: 'Nomor meja / nama (opsional)')),
      const SizedBox(height: 12),
      TextField(controller: _notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Catatan (opsional)')),
      const SizedBox(height: 16),
      for (final l in cart.lines)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(child: Text('${l.qty}× ${l.item.name}')),
            Text(rupiah.format(l.total)),
          ]),
        ),
      const Divider(height: 24),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Subtotal', style: TextStyle(fontWeight: FontWeight.w700)),
        Text(rupiah.format(cart.subtotal), style: const TextStyle(fontWeight: FontWeight.w700)),
      ]),
      ..._errorBox(),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: blocked ? null : _toPayment,
        child: _busy ? _spinner() : Text(needTable && _tableId == null ? 'Pilih meja dulu' : 'Lanjut ke Pembayaran'),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        icon: const Icon(Icons.bookmark_add_outlined),
        label: Text(_editing ? 'Simpan Perubahan' : 'Simpan Order (bayar nanti)'),
        onPressed: blocked ? null : _save,
      ),
      if (_offlineOffer) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.cloud_off),
          label: const Text('Bayar Offline (simpan ke antrean)'),
          onPressed: () => setState(() { _error = null; _stage = _Stage.pay; }),
        ),
      ],
    ];
  }

  List<Widget> _savedView() {
    final order = _order;
    return [
      const SizedBox(height: 24),
      Icon(_queued ? Icons.cloud_upload_outlined : Icons.bookmark_added, size: 72,
          color: _queued ? SaporeColors.terracotta : SaporeColors.navy),
      const SizedBox(height: 12),
      Text(_queued ? 'Order masuk antrean offline' : 'Order tersimpan',
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      if (_queued)
        const Text('Order dibuat di server begitu koneksi kembali, dan menunggu pembayaran. Pantau di ikon antrean pada layar kasir.',
            textAlign: TextAlign.center)
      else if (order != null) ...[
        _row('No. Order', order.number),
        _row('Total', rupiah.format(order.total), big: true),
        const SizedBox(height: 8),
        const Text('Belum dibayar. Lanjutkan kapan saja dari Riwayat > Open: Bayar, Tambah / Ubah Pesanan, atau Void.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: SaporeColors.textMuted)),
      ],
      const SizedBox(height: 24),
      if (!_queued && order != null) ...[
        FilledButton(onPressed: () => setState(() { _error = null; _stage = _Stage.pay; }), child: const Text('Bayar Sekarang')),
        const SizedBox(height: 8),
      ],
      OutlinedButton(onPressed: () => context.pop(), child: const Text('Kembali ke Kasir')),
    ];
  }

  List<Widget> _payment() {
    final order = _order;
    final offline = order == null;
    final canConfirm = !_busy &&
        (_method != PaymentMethod.cash || (offline ? _received > 0 : _received >= order.total));

    return [
      if (offline)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SaporeColors.terracotta.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'Mode offline: total (pajak & service) baru dihitung server saat pesanan terkirim, '
            'jadi kembalian tidak bisa dihitung di app. Hitung manual dari total pesanan.',
            style: TextStyle(fontSize: 13),
          ),
        )
      else ...[
        _row('Subtotal', rupiah.format(order.subtotal)),
        _row('Pajak (${rateLabel(order.taxRate)}%)', rupiah.format(order.taxAmount)),
        _row('Service (${rateLabel(order.serviceRate)}%)', rupiah.format(order.serviceAmount)),
        const Divider(height: 24),
        _row('Total', rupiah.format(order.total), big: true),
      ],
      const SizedBox(height: 20),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final m in PaymentMethod.values)
          ChoiceChip(
            avatar: Icon(m.icon, size: 18, color: _method == m ? Colors.white : SaporeColors.navy),
            label: Text(m.label),
            selected: _method == m,
            selectedColor: SaporeColors.navy,
            labelStyle: TextStyle(color: _method == m ? Colors.white : SaporeColors.textDark),
            onSelected: (_) => setState(() => _method = m),
          ),
      ]),
      if (_method == PaymentMethod.cash) ...[
        const SizedBox(height: 16),
        TextField(
          controller: _cash,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Uang diterima', prefixText: 'Rp '),
        ),
        if (!offline) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final v in cashSuggestions(order.total))
              ActionChip(
                label: Text(v == order.total.ceil() ? 'Uang pas' : rupiah.format(v)),
                onPressed: () => setState(() => _cash.text = '$v'),
              ),
          ]),
          const SizedBox(height: 12),
          if (_cash.text.isNotEmpty)
            _received >= order.total
                ? _row('Kembalian', rupiah.format(_received - order.total), big: true, color: SaporeColors.sage)
                : _row('Kurang', rupiah.format(order.total - _received), color: Theme.of(context).colorScheme.error),
        ],
      ],
      ..._errorBox(),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: canConfirm ? _confirm : null,
        child: _busy ? _spinner() : Text(offline ? 'Simpan ke Antrean' : 'Konfirmasi Pembayaran'),
      ),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: _busy ? null : _confirmBack, child: Text(_voidOnBack ? 'Batalkan' : 'Kembali')),
    ];
  }

  List<Widget> _done() {
    final paid = _paid;
    return [
      const SizedBox(height: 24),
      Icon(_queued ? Icons.cloud_upload_outlined : Icons.check_circle, size: 72,
          color: _queued ? SaporeColors.terracotta : SaporeColors.sage),
      const SizedBox(height: 12),
      Text(_queued ? 'Tersimpan di antrean offline' : 'Pembayaran berhasil',
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      if (_queued)
        const Text('Pesanan akan dikirim otomatis saat koneksi kembali. Pantau di ikon antrean pada layar kasir.',
            textAlign: TextAlign.center)
      else if (paid != null) ...[
        _row('No. Order', paid.number),
        _row('Total', rupiah.format(paid.total), big: true),
        _row('Metode', PaymentMethod.fromCode(paid.paymentMethod).label),
        if (paid.paymentMethod == 'cash') ...[
          _row('Diterima', rupiah.format(paid.amountPaid ?? 0)),
          _row('Kembalian', rupiah.format(paid.changeAmount ?? 0), big: true, color: SaporeColors.sage),
        ],
      ],
      const SizedBox(height: 24),
      if (!_queued && paid != null) ...[
        FilledButton.icon(
          icon: const Icon(Icons.print),
          label: const Text('Cetak Struk'),
          onPressed: () async {
            if (!ref.read(printerControllerProvider).isSet) {
              context.push('/printer');
              return;
            }
            final err = await ref.read(printerControllerProvider.notifier).printOrderReceipt(paid.uuid);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'Struk dikirim ke printer')));
            }
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.receipt_long),
          label: const Text('Lihat Struk'),
          onPressed: () => context.push('/orders/${paid.uuid}/receipt'),
        ),
        const SizedBox(height: 8),
      ],
      FilledButton(onPressed: () => context.pop(), child: const Text('Pesanan Baru')),
    ];
  }

  Widget _row(String l, String v, {bool big = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(l, style: TextStyle(fontSize: big ? 18 : 14)),
          Text(v, style: TextStyle(fontSize: big ? 20 : 14, fontWeight: big ? FontWeight.w800 : FontWeight.w500, color: color)),
        ]),
      );
}
