import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';

const _cashUuid = Uuid();

class CashManagerRepository {
  CashManagerRepository._();
  static final CashManagerRepository instance = CashManagerRepository._();

  Future<Database> get _database => AppDatabase.instance.database;

  static int parseAmountToPaisa(String input) {
    final value = double.tryParse(input.trim().replaceAll(',', ''));
    if (value == null || !value.isFinite || value <= 0) {
      throw ArgumentError('Enter an amount greater than zero.');
    }
    final paisa = (value * 100).round();
    if (paisa <= 0) throw ArgumentError('Amount is too small.');
    return paisa;
  }

  static String formatPaisa(int paisa) {
    final rupees = paisa.abs() ~/ 100;
    final fraction = (paisa.abs() % 100).toString().padLeft(2, '0');
    return '${paisa < 0 ? '-' : ''}৳$rupees.$fraction';
  }

  Future<List<Map<String, Object?>>> getAccounts({bool activeOnly = true}) async {
    final db = await _database;
    return db.rawQuery('''
      SELECT a.*,
        a.opening_balance_paisa + COALESCE(SUM(
          CASE
            WHEN t.status = 'posted' AND t.transaction_type IN ('income','transfer_in','adjustment_in','reversal_in') THEN t.amount_paisa
            WHEN t.status = 'posted' AND t.transaction_type IN ('expense','user_withdrawal','transfer_out','adjustment_out','reversal_out') THEN -t.amount_paisa
            ELSE 0
          END
        ), 0) AS current_balance_paisa
      FROM cash_accounts a
      LEFT JOIN cash_transactions t ON t.account_id = a.id
      ${activeOnly ? "WHERE a.is_active = 1" : ""}
      GROUP BY a.id
      ORDER BY a.is_active DESC, a.name COLLATE NOCASE
    ''');
  }

  Future<int> createAccount({
    required String name,
    required String accountType,
    required int openingBalancePaisa,
    String reference = '',
    String description = '',
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) throw ArgumentError('Account name is required.');
    if (!{'cash','bank','mobile_wallet','other'}.contains(accountType)) {
      throw ArgumentError('Choose a valid account type.');
    }
    if (openingBalancePaisa < 0) throw ArgumentError('Opening balance cannot be negative.');
    final db = await _database;
    final now = DateTime.now().toIso8601String();
    return db.insert('cash_accounts', {
      'name': cleanName,
      'account_type': accountType,
      'opening_balance_paisa': openingBalancePaisa,
      'currency': 'BDT',
      'account_reference': reference.trim(),
      'description': description.trim(),
      'is_active': 1,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<void> setAccountActive(int accountId, bool active) async {
    final db = await _database;
    await db.update('cash_accounts', {
      'is_active': active ? 1 : 0,
      'updated_at': DateTime.now().toIso8601String(),
    }, where: 'id = ?', whereArgs: [accountId]);
  }

  Future<List<Map<String, Object?>>> getCategories({
    required String transactionType,
    required String financialScope,
  }) async {
    final db = await _database;
    return db.query('cash_categories',
      where: 'transaction_type = ? AND financial_scope = ? AND is_active = 1',
      whereArgs: [transactionType, financialScope],
      orderBy: 'name COLLATE NOCASE');
  }

  Future<List<Map<String, Object?>>> searchUsers(String query) async {
    final db = await _database;
    final term = query.trim();
    return db.query('users',
      columns: ['id','name','phone'],
      where: 'archived = 0 AND (? = "" OR name LIKE ? OR phone LIKE ?)',
      whereArgs: [term, '%$term%', '%$term%'],
      orderBy: 'name COLLATE NOCASE',
      limit: 30);
  }

  Future<int> _balancePaisa(Transaction txn, int accountId) async {
    final rows = await txn.rawQuery('''
      SELECT a.opening_balance_paisa + COALESCE(SUM(
        CASE
          WHEN t.status = 'posted' AND t.transaction_type IN ('income','transfer_in','adjustment_in','reversal_in') THEN t.amount_paisa
          WHEN t.status = 'posted' AND t.transaction_type IN ('expense','user_withdrawal','transfer_out','adjustment_out','reversal_out') THEN -t.amount_paisa
          ELSE 0
        END
      ), 0) AS balance
      FROM cash_accounts a
      LEFT JOIN cash_transactions t ON t.account_id = a.id
      WHERE a.id = ?
      GROUP BY a.id
    ''', [accountId]);
    if (rows.isEmpty) throw StateError('Account not found.');
    return (rows.first['balance'] as num).toInt();
  }

  Future<int> addTransaction({
    required int accountId,
    required String transactionType,
    required String financialScope,
    required int amountPaisa,
    int? categoryId,
    int? userId,
    String note = '',
    String reference = '',
    DateTime? transactionDate,
    String? idempotencyKey,
  }) async {
    if (!{'income','expense','user_withdrawal'}.contains(transactionType)) {
      throw ArgumentError('Unsupported transaction type.');
    }
    if (!{'business','personal'}.contains(financialScope)) {
      throw ArgumentError('Choose business or personal.');
    }
    if (amountPaisa <= 0) throw ArgumentError('Amount must be greater than zero.');
    if (transactionType == 'user_withdrawal' && userId == null) {
      throw ArgumentError('Select a UserHub user for a payout.');
    }
    if (transactionType == 'user_withdrawal' && financialScope != 'business') {
      throw ArgumentError('User withdrawals must be recorded as business payouts.');
    }
    final db = await _database;
    return db.transaction((txn) async {
      final account = await txn.query('cash_accounts',
        where: 'id = ? AND is_active = 1', whereArgs: [accountId], limit: 1);
      if (account.isEmpty) throw StateError('This account is inactive or unavailable.');
      if (transactionType != 'income') {
        final balance = await _balancePaisa(txn, accountId);
        if (balance < amountPaisa) {
          throw StateError('Insufficient balance. Available: ${formatPaisa(balance)}.');
        }
      }
      if (userId != null) {
        final user = await txn.query('users', columns: ['id'],
          where: 'id = ? AND archived = 0', whereArgs: [userId], limit: 1);
        if (user.isEmpty) throw StateError('Selected user is unavailable.');
      }
      final now = DateTime.now().toIso8601String();
      return txn.insert('cash_transactions', {
        'transaction_code': 'CASH-${_cashUuid.v4()}',
        'account_id': accountId,
        'transaction_type': transactionType,
        'financial_scope': financialScope,
        'amount_paisa': amountPaisa,
        'category_id': categoryId,
        'user_id': userId,
        'note': note.trim(),
        'reference': reference.trim(),
        'transaction_date': (transactionDate ?? DateTime.now()).toIso8601String(),
        'created_at': now,
        'status': 'posted',
        'idempotency_key': idempotencyKey ?? _cashUuid.v4(),
      });
    });
  }

  Future<String> createTransfer({
    required int fromAccountId,
    required int toAccountId,
    required int amountPaisa,
    String note = '',
    DateTime? transactionDate,
  }) async {
    if (fromAccountId == toAccountId) throw ArgumentError('Choose two different accounts.');
    if (amountPaisa <= 0) throw ArgumentError('Transfer amount must be greater than zero.');
    final db = await _database;
    final groupId = _cashUuid.v4();
    await db.transaction((txn) async {
      final source = await txn.query('cash_accounts',
        where: 'id = ? AND is_active = 1', whereArgs: [fromAccountId], limit: 1);
      final destination = await txn.query('cash_accounts',
        where: 'id = ? AND is_active = 1', whereArgs: [toAccountId], limit: 1);
      if (source.isEmpty || destination.isEmpty) throw StateError('Both accounts must be active.');
      final balance = await _balancePaisa(txn, fromAccountId);
      if (balance < amountPaisa) {
        throw StateError('Insufficient balance. Available: ${formatPaisa(balance)}.');
      }
      final now = DateTime.now().toIso8601String();
      final date = (transactionDate ?? DateTime.now()).toIso8601String();
      await txn.insert('cash_transactions', {
        'transaction_code': 'CASH-${_cashUuid.v4()}',
        'account_id': fromAccountId, 'transaction_type': 'transfer_out',
        'financial_scope': 'internal', 'amount_paisa': amountPaisa,
        'transfer_group_id': groupId, 'note': note.trim(),
        'transaction_date': date, 'created_at': now, 'status': 'posted',
      });
      await txn.insert('cash_transactions', {
        'transaction_code': 'CASH-${_cashUuid.v4()}',
        'account_id': toAccountId, 'transaction_type': 'transfer_in',
        'financial_scope': 'internal', 'amount_paisa': amountPaisa,
        'transfer_group_id': groupId, 'note': note.trim(),
        'transaction_date': date, 'created_at': now, 'status': 'posted',
      });
    });
    return groupId;
  }

  Future<int> reverseTransaction(int transactionId, {required String reason}) async {
    if (reason.trim().isEmpty) throw ArgumentError('A reversal reason is required.');
    final db = await _database;
    return db.transaction((txn) async {
      final rows = await txn.query('cash_transactions',
        where: 'id = ? AND status = ?', whereArgs: [transactionId, 'posted'], limit: 1);
      if (rows.isEmpty) throw StateError('Transaction is not available for reversal.');
      final original = rows.first;
      final type = original['transaction_type'] as String;
      if (type == 'transfer_in' || type == 'transfer_out' || type.startsWith('adjustment_') || type.startsWith('reversal_')) {
        throw StateError('This transaction type requires a dedicated correction workflow.');
      }
      final accountId = (original['account_id'] as num).toInt();
      final amount = (original['amount_paisa'] as num).toInt();
      final wasIncoming = type == 'income';
      if (wasIncoming) {
        final balance = await _balancePaisa(txn, accountId);
        if (balance < amount) throw StateError('Cannot reverse: the account no longer has enough funds.');
      }
      final now = DateTime.now().toIso8601String();
      final reversalId = await txn.insert('cash_transactions', {
        'transaction_code': 'CASH-${_cashUuid.v4()}',
        'account_id': accountId,
        'transaction_type': wasIncoming ? 'reversal_out' : 'reversal_in',
        'financial_scope': original['financial_scope'],
        'amount_paisa': amount,
        'user_id': original['user_id'],
        'note': 'Reversal of ${original['transaction_code']}: ${reason.trim()}',
        'reference': original['transaction_code'],
        'transaction_date': now,
        'created_at': now,
        'status': 'posted',
        'reversal_of_id': transactionId,
      });
      await txn.update('cash_transactions', {'status': 'reversed'},
        where: 'id = ?', whereArgs: [transactionId]);
      return reversalId;
    });
  }

  Future<int> reconcileAccount({
    required int accountId,
    required int countedBalancePaisa,
    required String reason,
  }) async {
    if (countedBalancePaisa < 0) throw ArgumentError('Counted balance cannot be negative.');
    if (reason.trim().isEmpty) throw ArgumentError('Enter a reconciliation reason.');
    final db = await _database;
    return db.transaction((txn) async {
      final account = await txn.query('cash_accounts',
        where: 'id = ? AND is_active = 1', whereArgs: [accountId], limit: 1);
      if (account.isEmpty) throw StateError('Account is inactive or unavailable.');
      final expected = await _balancePaisa(txn, accountId);
      final difference = countedBalancePaisa - expected;
      int? adjustmentId;
      if (difference != 0) {
        final now = DateTime.now().toIso8601String();
        adjustmentId = await txn.insert('cash_transactions', {
          'transaction_code': 'CASH-${_cashUuid.v4()}',
          'account_id': accountId,
          'transaction_type': difference > 0 ? 'adjustment_in' : 'adjustment_out',
          'financial_scope': 'internal',
          'amount_paisa': difference.abs(),
          'note': 'Cash reconciliation: ${reason.trim()}',
          'transaction_date': now,
          'created_at': now,
          'status': 'posted',
        });
      }
      return txn.insert('cash_reconciliations', {
        'account_id': accountId,
        'expected_balance_paisa': expected,
        'counted_balance_paisa': countedBalancePaisa,
        'difference_paisa': difference,
        'reason': reason.trim(),
        'transaction_id': adjustmentId,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<List<Map<String, Object?>>> getTransactions({int limit = 100}) async {
    final db = await _database;
    return db.rawQuery('''
      SELECT t.*, a.name AS account_name, u.name AS user_name, u.phone AS user_phone,
             c.name AS category_name
      FROM cash_transactions t
      JOIN cash_accounts a ON a.id = t.account_id
      LEFT JOIN users u ON u.id = t.user_id
      LEFT JOIN cash_categories c ON c.id = t.category_id
      ORDER BY t.transaction_date DESC, t.id DESC
      LIMIT ?
    ''', [limit.clamp(1, 500)]);
  }

  Future<Map<String, int>> getSummary({DateTime? from, DateTime? until}) async {
    final db = await _database;
    final accounts = await getAccounts(activeOnly: false);
    final total = accounts.fold<int>(0, (sum, row) => sum + (row['current_balance_paisa'] as num).toInt());
    final where = <String>["status = 'posted'"];
    final args = <Object?>[];
    if (from != null) { where.add('transaction_date >= ?'); args.add(from.toIso8601String()); }
    if (until != null) { where.add('transaction_date < ?'); args.add(until.toIso8601String()); }
    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN transaction_type = 'income' AND financial_scope = 'business' THEN amount_paisa ELSE 0 END),0) AS business_income,
        COALESCE(SUM(CASE WHEN transaction_type = 'income' AND financial_scope = 'personal' THEN amount_paisa ELSE 0 END),0) AS personal_income,
        COALESCE(SUM(CASE WHEN transaction_type = 'expense' AND financial_scope = 'business' THEN amount_paisa ELSE 0 END),0) AS business_expense,
        COALESCE(SUM(CASE WHEN transaction_type = 'expense' AND financial_scope = 'personal' THEN amount_paisa ELSE 0 END),0) AS personal_expense,
        COALESCE(SUM(CASE WHEN transaction_type = 'user_withdrawal' THEN amount_paisa ELSE 0 END),0) AS user_withdrawals
      FROM cash_transactions WHERE ${where.join(' AND ')}
    ''', args);
    final row = rows.first;
    return {
      'total_balance': total,
      for (final key in ['business_income','personal_income','business_expense','personal_expense','user_withdrawals'])
        key: (row[key] as num).toInt(),
    };
  }

  Future<List<Map<String, Object?>>> getReconciliations({int limit = 50}) async {
    final db = await _database;
    return db.rawQuery('''
      SELECT r.*, a.name AS account_name
      FROM cash_reconciliations r JOIN cash_accounts a ON a.id = r.account_id
      ORDER BY r.created_at DESC LIMIT ?
    ''', [limit.clamp(1, 200)]);
  }
}
