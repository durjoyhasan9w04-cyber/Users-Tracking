// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import '../data/cash_manager_repository.dart';

class CashManagerPage extends StatefulWidget {
  const CashManagerPage({super.key});
  @override
  State<CashManagerPage> createState() => _CashManagerPageState();
}

class _CashManagerPageState extends State<CashManagerPage> {
  final _repo = CashManagerRepository.instance;
  late Future<_CashSnapshot> _snapshot;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _snapshot = Future.wait([
      _repo.getAccounts(activeOnly: false),
      _repo.getTransactions(limit: 30),
      _repo.getSummary(),
    ]).then((values) => _CashSnapshot(
      accounts: values[0] as List<Map<String, Object?>>,
      transactions: values[1] as List<Map<String, Object?>>,
      summary: values[2] as Map<String, int>,
    ));
    if (mounted) setState(() {});
  }

  String _money(Object? value) => CashManagerRepository.formatPaisa((value as num?)?.toInt() ?? 0);
  String _accountType(String value) => switch (value) {
    'cash' => 'Physical cash',
    'bank' => 'Bank',
    'mobile_wallet' => 'Mobile wallet',
    _ => 'Other',
  };

  Future<void> _addAccount() async {
    final result = await showDialog<bool>(context: context, builder: (_) => const _AccountDialog());
    if (result == true) _reload();
  }

  Future<void> _addTransaction(String initialType) async {
    final result = await showDialog<bool>(context: context, builder: (_) => _CashEntryDialog(initialType: initialType));
    if (result == true) _reload();
  }

  Future<void> _transfer(List<Map<String, Object?>> accounts) async {
    final result = await showDialog<bool>(context: context, builder: (_) => _TransferDialog(accounts: accounts));
    if (result == true) _reload();
  }

  Future<void> _reconcile(List<Map<String, Object?>> accounts) async {
    final result = await showDialog<bool>(context: context, builder: (_) => _ReconcileDialog(accounts: accounts));
    if (result == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0A110F);
    const surface = Color(0xFF111B18);
    const accent = Color(0xFF3DDC97);
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('USERHUB', style: TextStyle(fontSize: 11, letterSpacing: 1.2, color: accent, fontWeight: FontWeight.w800)),
          Text('Cash Manager', style: TextStyle(fontWeight: FontWeight.w800)),
        ]),
        actions: [IconButton(tooltip: 'Refresh balances', onPressed: _reload, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: FutureBuilder<_CashSnapshot>(
        future: _snapshot,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Could not load Cash Manager: ${snap.error}', textAlign: TextAlign.center),
            ));
          }
          final data = snap.data!;
          final summary = data.summary;
          final accounts = data.accounts;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF173B30), Color(0xFF111B18)]),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFF285342)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('TOTAL AVAILABLE BALANCE', style: TextStyle(color: Color(0xFFB5C9BF), fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(_money(summary['total_balance']), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, fontFeatures: [FontFeature.tabularFigures()])),
                    const SizedBox(height: 18),
                    Row(children: [
                      Expanded(child: _SummaryValue(label: 'Business income', value: _money(summary['business_income']), color: accent)),
                      Expanded(child: _SummaryValue(label: 'Personal income', value: _money(summary['personal_income']), color: const Color(0xFF8FC7FF))),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: _SummaryValue(label: 'Business expense', value: _money(summary['business_expense']), color: const Color(0xFFFFA36C))),
                      Expanded(child: _SummaryValue(label: 'Personal expense', value: _money(summary['personal_expense']), color: const Color(0xFFFF7D7D))),
                    ]),
                    const SizedBox(height: 14),
                    _SummaryValue(label: 'User withdrawals', value: _money(summary['user_withdrawals']), color: const Color(0xFFF5B94A)),
                  ]),
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: _ActionButton(icon: Icons.add_circle_outline, label: 'Add money', color: accent, onTap: () => _addTransaction('income'))),
                  const SizedBox(width: 10),
                  Expanded(child: _ActionButton(icon: Icons.remove_circle_outline, label: 'Expense / payout', color: const Color(0xFFFF8A72), onTap: () => _addTransaction('expense'))),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _ActionButton(icon: Icons.account_balance_wallet_outlined, label: 'New account', color: const Color(0xFF8FC7FF), onTap: _addAccount)),
                  const SizedBox(width: 10),
                  Expanded(child: _ActionButton(icon: Icons.swap_horiz_rounded, label: 'Transfer', color: const Color(0xFFF5B94A), onTap: () => _transfer(accounts))),
                ]),
                const SizedBox(height: 10),
                SizedBox(width: double.infinity, child: OutlinedButton.icon(
                  onPressed: accounts.isEmpty ? null : () => _reconcile(accounts),
                  icon: const Icon(Icons.fact_check_outlined),
                  label: const Text('Reconcile account balance'),
                )),
                const SizedBox(height: 22),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Your accounts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  TextButton.icon(onPressed: _addAccount, icon: const Icon(Icons.add, size: 18), label: const Text('Add')),
                ]),
                if (accounts.isEmpty)
                  const _EmptyCashState(title: 'No accounts yet', subtitle: 'Add your cash, bank or mobile wallet account to get started.')
                else
                  ...accounts.map((account) {
                    final active = (account['is_active'] as num).toInt() == 1;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 9),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFF25372F))),
                      child: Row(children: [
                        Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF1C352C), borderRadius: BorderRadius.circular(13)),
                          child: Icon(_iconForAccount(account['account_type'] as String), color: accent)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(account['name'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(_accountType(account['account_type'] as String) + (active ? '' : ' · Inactive'), style: const TextStyle(color: Color(0xFF9BAAA2), fontSize: 12)),
                        ])),
                        Text(_money(account['current_balance_paisa']), style: TextStyle(fontWeight: FontWeight.w900, color: active ? Colors.white : const Color(0xFF89928D))),
                        PopupMenuButton<String>(
                          onSelected: (value) async {
                            await _repo.setAccountActive((account['id'] as num).toInt(), value == 'activate');
                            _reload();
                          },
                          itemBuilder: (_) => [PopupMenuItem(value: active ? 'deactivate' : 'activate', child: Text(active ? 'Deactivate account' : 'Activate account'))],
                        ),
                      ]),
                    );
                  }),
                const SizedBox(height: 16),
                const Text('Recent transactions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                if (data.transactions.isEmpty)
                  const _EmptyCashState(title: 'No transactions yet', subtitle: 'Your income, expenses, payouts and transfers will appear here.')
                else
                  ...data.transactions.map((tx) {
                    final type = tx['transaction_type'] as String;
                    final incoming = {'income','transfer_in','adjustment_in','reversal_in'}.contains(type);
                    final title = switch (type) {
                      'income' => (tx['financial_scope'] == 'business' ? 'Business income' : 'Personal income'),
                      'expense' => (tx['financial_scope'] == 'business' ? 'Business expense' : 'Personal expense'),
                      'user_withdrawal' => 'User withdrawal',
                      'transfer_in' => 'Transfer received',
                      'transfer_out' => 'Transfer sent',
                      'adjustment_in' => 'Balance adjustment',
                      'adjustment_out' => 'Balance adjustment',
                      'reversal_in' => 'Transaction reversal',
                      'reversal_out' => 'Transaction reversal',
                      _ => 'Transaction',
                    };
                    final amount = (tx['amount_paisa'] as num).toInt();
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      leading: CircleAvatar(backgroundColor: const Color(0xFF172720), child: Icon(incoming ? Icons.south_west_rounded : Icons.north_east_rounded, color: incoming ? accent : const Color(0xFFFF8A72))),
                      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                      subtitle: Text([
                        tx['user_name']?.toString() ?? tx['account_name']?.toString() ?? '',
                        tx['note']?.toString() ?? '',
                      ].where((s) => s.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: Text('${incoming ? '+' : '−'}${_money(amount)}', style: TextStyle(fontWeight: FontWeight.w900, color: incoming ? accent : const Color(0xFFFF8A72))),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }

  IconData _iconForAccount(String type) => switch (type) {
    'cash' => Icons.payments_outlined,
    'bank' => Icons.account_balance_outlined,
    'mobile_wallet' => Icons.phone_android_rounded,
    _ => Icons.wallet_outlined,
  };
}

class _CashSnapshot {
  const _CashSnapshot({required this.accounts, required this.transactions, required this.summary});
  final List<Map<String, Object?>> accounts;
  final List<Map<String, Object?>> transactions;
  final Map<String, int> summary;
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: Color(0xFFB5C9BF), fontSize: 11)),
    const SizedBox(height: 3),
    Text(value, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w900)),
  ]);
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF111B18),
    borderRadius: BorderRadius.circular(15),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 7),
          Flexible(child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis)),
        ]),
      ),
    ),
  );
}

class _EmptyCashState extends StatelessWidget {
  const _EmptyCashState({required this.title, required this.subtitle});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: const Color(0xFF111B18), borderRadius: BorderRadius.circular(17)),
    child: Column(children: [
      const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFF3DDC97), size: 30),
      const SizedBox(height: 8),
      Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF9BAAA2), fontSize: 12)),
    ]),
  );
}

class _AccountDialog extends StatefulWidget {
  const _AccountDialog();
  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  final _name = TextEditingController();
  final _opening = TextEditingController(text: '0');
  final _reference = TextEditingController();
  final _description = TextEditingController();
  String _type = 'cash';
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose(); _opening.dispose(); _reference.dispose(); _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final opening = _opening.text.trim().isEmpty ? 0 : (double.tryParse(_opening.text.replaceAll(',', '')) ?? -1);
      if (opening < 0 || !opening.isFinite) throw ArgumentError('Enter a valid opening balance.');
      await CashManagerRepository.instance.createAccount(
        name: _name.text, accountType: _type,
        openingBalancePaisa: (opening * 100).round(),
        reference: _reference.text, description: _description.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add account'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: _name, autofocus: true, decoration: const InputDecoration(labelText: 'Account name')),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(initialValue: _type, decoration: const InputDecoration(labelText: 'Account type'),
        items: const [
          DropdownMenuItem(value: 'cash', child: Text('Physical cash')),
          DropdownMenuItem(value: 'bank', child: Text('Bank account')),
          DropdownMenuItem(value: 'mobile_wallet', child: Text('Mobile wallet')),
          DropdownMenuItem(value: 'other', child: Text('Other')),
        ], onChanged: (v) => setState(() => _type = v ?? 'cash')),
      TextField(controller: _opening, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Opening balance (৳)')),
      TextField(controller: _reference, decoration: const InputDecoration(labelText: 'Account reference (optional)')),
      TextField(controller: _description, decoration: const InputDecoration(labelText: 'Description (optional)')),
    ])),
    actions: [
      TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : 'Create account')),
    ],
  );
}

class _CashEntryDialog extends StatefulWidget {
  const _CashEntryDialog({required this.initialType});
  final String initialType;
  @override
  State<_CashEntryDialog> createState() => _CashEntryDialogState();
}

class _CashEntryDialogState extends State<_CashEntryDialog> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _reference = TextEditingController();
  late String _type;
  String _scope = 'business';
  int? _accountId;
  int? _userId;
  String _userLabel = '';
  bool _saving = false;
  List<Map<String, Object?>> _accounts = const [];

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    CashManagerRepository.instance.getAccounts().then((v) {
      if (mounted) setState(() { _accounts = v; _accountId ??= v.isEmpty ? null : (v.first['id'] as num).toInt(); });
    });
  }

  @override
  void dispose() { _amount.dispose(); _note.dispose(); _reference.dispose(); super.dispose(); }

  Future<void> _selectUser() async {
    final user = await showDialog<Map<String, Object?>>(
      context: context, builder: (_) => const _UserPickerDialog());
    if (user != null) {
      setState(() {
        _userId = (user['id'] as num).toInt();
        _userLabel = '${user['name']} · ${user['phone']}';
      });
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final amount = CashManagerRepository.parseAmountToPaisa(_amount.text);
      if (_accountId == null) throw StateError('Create or select an account first.');
      await CashManagerRepository.instance.addTransaction(
        accountId: _accountId!, transactionType: _type,
        financialScope: _type == 'user_withdrawal' ? 'business' : _scope,
        amountPaisa: amount, userId: _type == 'user_withdrawal' ? _userId : null,
        note: _note.text, reference: _reference.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Record money movement'),
    content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<String>(initialValue: _type, decoration: const InputDecoration(labelText: 'Transaction type'),
        items: const [
          DropdownMenuItem(value: 'income', child: Text('Money received')),
          DropdownMenuItem(value: 'expense', child: Text('Expense')),
          DropdownMenuItem(value: 'user_withdrawal', child: Text('User withdrawal')),
        ], onChanged: (v) => setState(() { _type = v ?? 'income'; if (_type == 'user_withdrawal') _scope = 'business'; })),
      const SizedBox(height: 8),
      if (_type != 'user_withdrawal')
        DropdownButtonFormField<String>(initialValue: _scope, decoration: const InputDecoration(labelText: 'Financial type'),
          items: const [
            DropdownMenuItem(value: 'business', child: Text('Business')),
            DropdownMenuItem(value: 'personal', child: Text('Personal')),
          ], onChanged: (v) => setState(() => _scope = v ?? 'business')),
      DropdownButtonFormField<int>(initialValue: _accountId, decoration: const InputDecoration(labelText: 'Account'),
        items: _accounts.map((a) => DropdownMenuItem(value: (a['id'] as num).toInt(), child: Text(a['name'] as String))).toList(),
        onChanged: (v) => setState(() => _accountId = v)),
      TextField(controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount (৳)')),
      if (_type == 'user_withdrawal') ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: _selectUser, icon: const Icon(Icons.person_search), label: Text(_userLabel.isEmpty ? 'Select UserHub user' : _userLabel)),
      ],
      TextField(controller: _note, decoration: const InputDecoration(labelText: 'Note (optional)')),
      TextField(controller: _reference, decoration: const InputDecoration(labelText: 'Reference (optional)')),
    ]))),
    actions: [
      TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : 'Save transaction')),
    ],
  );
}

class _UserPickerDialog extends StatefulWidget {
  const _UserPickerDialog();
  @override
  State<_UserPickerDialog> createState() => _UserPickerDialogState();
}

class _UserPickerDialogState extends State<_UserPickerDialog> {
  String _query = '';
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Select user'),
    content: SizedBox(width: 420, height: 420, child: Column(children: [
      TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search name or phone'),
        onChanged: (v) => setState(() => _query = v)),
      const SizedBox(height: 8),
      Expanded(child: FutureBuilder<List<Map<String, Object?>>>(
        future: CashManagerRepository.instance.searchUsers(_query),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final users = snap.data!;
          if (users.isEmpty) return const Center(child: Text('No users found'));
          return ListView.builder(itemCount: users.length, itemBuilder: (_, i) {
            final user = users[i];
            return ListTile(
              dense: true,
              title: Text(user['name'] as String),
              subtitle: Text(user['phone'] as String),
              onTap: () => Navigator.pop(context, user),
            );
          });
        },
      )),
    ])),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))],
  );
}

class _TransferDialog extends StatefulWidget {
  const _TransferDialog({required this.accounts});
  final List<Map<String, Object?>> accounts;
  @override
  State<_TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends State<_TransferDialog> {
  int? _from;
  int? _to;
  final _amount = TextEditingController();
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.accounts.isNotEmpty) {
      _from = (widget.accounts.first['id'] as num).toInt();
      if (widget.accounts.length > 1) _to = (widget.accounts[1]['id'] as num).toInt();
    }
  }
  @override
  void dispose() { _amount.dispose(); _note.dispose(); super.dispose(); }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      if (_from == null || _to == null) throw StateError('Choose source and destination accounts.');
      await CashManagerRepository.instance.createTransfer(
        fromAccountId: _from!, toAccountId: _to!,
        amountPaisa: CashManagerRepository.parseAmountToPaisa(_amount.text), note: _note.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    DropdownButtonFormField<int> field(String label, int? value, ValueChanged<int?> changed) => DropdownButtonFormField<int>(
      initialValue: value, decoration: InputDecoration(labelText: label),
      items: widget.accounts.map((a) => DropdownMenuItem(value: (a['id'] as num).toInt(), child: Text(a['name'] as String))).toList(),
      onChanged: changed);
    return AlertDialog(
      title: const Text('Transfer between accounts'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        field('From account', _from, (v) => setState(() => _from = v)),
        field('To account', _to, (v) => setState(() => _to = v)),
        TextField(controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount (৳)')),
        TextField(controller: _note, decoration: const InputDecoration(labelText: 'Note (optional)')),
      ]),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Transferring…' : 'Transfer')),
      ],
    );
  }
}

class _ReconcileDialog extends StatefulWidget {
  const _ReconcileDialog({required this.accounts});
  final List<Map<String, Object?>> accounts;
  @override
  State<_ReconcileDialog> createState() => _ReconcileDialogState();
}

class _ReconcileDialogState extends State<_ReconcileDialog> {
  int? _accountId;
  final _counted = TextEditingController();
  final _reason = TextEditingController();
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    if (widget.accounts.isNotEmpty) _accountId = (widget.accounts.first['id'] as num).toInt();
  }
  @override
  void dispose() { _counted.dispose(); _reason.dispose(); super.dispose(); }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      if (_accountId == null) throw StateError('Select an account.');
      final raw = double.tryParse(_counted.text.replaceAll(',', ''));
      if (raw == null || !raw.isFinite || raw < 0) throw ArgumentError('Enter a valid counted balance.');
      await CashManagerRepository.instance.reconcileAccount(
        accountId: _accountId!, countedBalancePaisa: (raw * 100).round(), reason: _reason.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Reconcile account'),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<int>(initialValue: _accountId, decoration: const InputDecoration(labelText: 'Account'),
        items: widget.accounts.map((a) => DropdownMenuItem(value: (a['id'] as num).toInt(), child: Text(a['name'] as String))).toList(),
        onChanged: (v) => setState(() => _accountId = v)),
      TextField(controller: _counted, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Actual counted balance (৳)')),
      TextField(controller: _reason, decoration: const InputDecoration(labelText: 'Reason (required)')),
    ]),
    actions: [
      TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : 'Save count')),
    ],
  );
}
