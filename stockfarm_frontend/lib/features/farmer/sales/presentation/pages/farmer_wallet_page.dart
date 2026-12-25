import 'dart:math';
import 'package:flutter/material.dart';
import '../../services/farmer_sales_service.dart';

class FarmerWalletPage extends StatefulWidget {
  final FarmerSalesService service;
  const FarmerWalletPage({super.key, required this.service});
  @override
  State<FarmerWalletPage> createState() => _FarmerWalletPageState();
}

class _FarmerWalletPageState extends State<FarmerWalletPage> {
  static const green = Color(0xFF214D35);
  Map<String, dynamic>? wallet, bank;
  List<Map<String, dynamic>> history = [];
  bool busy = false;
  String? error;
  String? requestKey;
  int? requestAmount;
  int number(dynamic v) => int.tryParse('$v') ?? 0;
  String money(dynamic v) => '₹${(number(v)/100).toStringAsFixed(2)}';
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    try {
      final w = await widget.service.wallet();
      final b = await widget.service.bankDetails();
      final h = await widget.service.settlements();
      if (mounted) setState(() { wallet = w; bank = b; history = h; });
    } catch (e) { if (mounted) setState(() => error = '$e'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> editBank() async {
    final result = await showDialog<Map<String,dynamic>>(context: context,
      builder: (_) => _BankDialog(bank: bank));
    if (result == null || !mounted) return;
    await submit(() => widget.service.saveBank(result));
  }
  Future<void> submit(Future<void> Function() action) async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    try { await action(); }
    catch (e) { if (mounted) setState(() => error = '$e'); }
    finally { if (mounted) setState(() => busy = false); }
    if (mounted && error == null) await load();
  }
  Future<void> withdraw() async {
    final available = number(wallet?['available_balance_paise']);
    final amount = await showDialog<int>(context: context, builder: (_) => _AmountDialog(available: available, retryAmount: requestAmount));
    if (amount == null || !mounted) return;
    if (requestKey == null) {
      requestKey = List.generate(24, (_) => Random.secure().nextInt(16).toRadixString(16)).join();
      requestAmount = amount;
    }
    await submit(() async {
      await widget.service.requestWithdrawal(requestAmount!, requestKey!);
      requestKey = null; requestAmount = null;
    });
  }
  Widget metric(String label, String key) => ListTile(dense: true, title: Text(label), trailing: Text(money(wallet?[key]), style: const TextStyle(fontWeight: FontWeight.bold)));
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF7F7EE),
    appBar: AppBar(title: const Text('Farmer Wallet'), actions: [IconButton(onPressed: busy ? null : load, icon: const Icon(Icons.refresh))]),
    body: RefreshIndicator(onRefresh: load, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(16), children: [
      const Text('DEMO MODE • No real bank transfers', style: TextStyle(color: green, fontWeight: FontWeight.bold)),
      if (busy) const LinearProgressIndicator(),
      if (error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(error!, style: const TextStyle(color: Colors.red))),
      if (wallet != null) ...[
        Card(color: green, child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Available for withdrawal', style: TextStyle(color: Colors.white70)),
          Text(money(wallet!['available_balance_paise']), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          FilledButton(onPressed: busy || bank == null || (requestKey == null && number(wallet!['available_balance_paise']) <= 0) ? null : withdraw, style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: green), child: Text(requestKey == null ? 'Request withdrawal' : 'Retry previous request')),
        ]))),
        Card(child: Column(children: [metric('Eligible earnings','eligible_earnings_paise'), metric('Pending earnings','pending_earnings_paise'), metric('Locked for settlement','locked_amount_paise'), metric('Already paid','settled_amount_paise'), metric('Disaster compensation','disaster_compensation_paise')])),
        const SizedBox(height: 16),
        Card(child: ListTile(leading: const Icon(Icons.account_balance), title: Text(bank == null ? 'Add demo bank account' : '${bank!['bank_name']}'), subtitle: Text(bank == null ? 'Required for withdrawals' : '${bank!['account_holder_name']} • ${bank!['account_number']}'), trailing: const Icon(Icons.edit_outlined), onTap: busy || requestKey != null ? null : editBank)),
        const SizedBox(height: 20),
        const Text('Settlement history', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: green)),
        if (history.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('No settlement requests yet.')),
        for (final item in history) Card(child: ListTile(title: Text('${money(item['amount_paise'])} • ${item['status']}'), subtitle: Text(['Request #${item['id']}', '${item['created_at'] ?? ''}', '${item['bank_name_snapshot'] ?? ''} • ****${item['account_last4'] ?? ''}', if (item['transfer_reference'] != null) 'Reference: ${item['transfer_reference']}', if (item['review_remarks'] != null) '${item['review_remarks']}'].join('\n')))),
      ],
    ])),
  );
}

class _BankDialog extends StatefulWidget {
  final Map<String,dynamic>? bank;
  const _BankDialog({this.bank});
  @override State<_BankDialog> createState() => _BankDialogState();
}
class _BankDialogState extends State<_BankDialog> {
  final form = GlobalKey<FormState>();
  late final Map<String,TextEditingController> fields;
  @override void initState() { super.initState(); fields = {for (final k in ['account_holder_name','bank_name','account_number','ifsc_code']) k: TextEditingController(text: k == 'account_number' ? '' : '${widget.bank?[k] ?? ''}')}; }
  @override void dispose() { for (final c in fields.values) { c.dispose(); } super.dispose(); }
  @override Widget build(BuildContext context) => AlertDialog(title: const Text('Demo bank details'), content: SingleChildScrollView(child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Text('Use dummy details only: account 000012345678 and IFSC TEST0000001.'),
    for (final k in fields.keys) TextFormField(controller: fields[k], decoration: InputDecoration(labelText: k.replaceAll('_',' ')), keyboardType: k == 'account_number' ? TextInputType.number : TextInputType.text, validator: (v) { final s = v?.trim() ?? ''; if (s.isEmpty || s.length > 100) return 'Enter valid details'; if (k == 'account_number' && !RegExp(r'^0000[0-9]{5,14}$').hasMatch(s)) return 'Use demo account'; if (k == 'ifsc_code' && !RegExp(r'^TEST0[A-Z0-9]{6}$').hasMatch(s.toUpperCase())) return 'Use demo IFSC'; return null; }),
  ]))), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(context, {for (final e in fields.entries) e.key:e.value.text.trim()}); }, child: const Text('Save'))]);
}
class _AmountDialog extends StatefulWidget {
  final int available; final int? retryAmount;
  const _AmountDialog({required this.available, this.retryAmount});
  @override State<_AmountDialog> createState() => _AmountDialogState();
}
class _AmountDialogState extends State<_AmountDialog> {
  final form = GlobalKey<FormState>();
  late final TextEditingController amount = TextEditingController(text: widget.retryAmount == null ? '' : (widget.retryAmount!/100).toStringAsFixed(2));
  @override void dispose() { amount.dispose(); super.dispose(); }
  int? parse(String s) { if (!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(s)) return null; final p=s.split('.'); return int.parse(p[0])*100+(p.length==2?int.parse(p[1].padRight(2,'0')):0); }
  @override Widget build(BuildContext context) => AlertDialog(title: const Text('Request demo withdrawal'), content: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [Text('Available: ₹${(widget.available/100).toStringAsFixed(2)}'), const Text('Requested funds will be locked until admin review.'), TextFormField(controller: amount, readOnly: widget.retryAmount != null, keyboardType: const TextInputType.numberWithOptions(decimal:true), decoration: const InputDecoration(labelText:'Amount (₹)'), validator: (v) { final n=parse(v?.trim() ?? ''); return n==null || n<=0 || n>1000000000 || (widget.retryAmount==null && n>widget.available) ? 'Enter a valid available amount' : null; })])), actions: [TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')), FilledButton(onPressed:(){if(form.currentState!.validate()) Navigator.pop(context,parse(amount.text.trim()));},child:const Text('Confirm request'))]);
}
