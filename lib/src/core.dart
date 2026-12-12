part of '../main.dart';

// ============================================================
// CONSTANTS
// ============================================================
const Color kPurple = Color(0xFF6C4CF1);
const Color kDeepPurple = Color(0xFF4930B9);
const Color kLightBg = Color(0xFFF7F6FC);
const Color kDarkBg = Color(0xFF121018);
const Color kGreen = Color(0xFF1B7F45);
const Color kRed = Color(0xFFB3261E);
const Color kOrange = Color(0xFFA45B00);

// ============================================================
// MODELS
// ============================================================
enum TxType { expense, income }

enum SpendingPeriod { daily, weekly, monthly }

class CategoryInfo {
  final String name;
  final IconData icon;
  final Color color;
  const CategoryInfo(this.name, this.icon, this.color);
}

const List<CategoryInfo> expenseCategories = [
  CategoryInfo('Food', Icons.restaurant, Color(0xFFFF7043)),
  CategoryInfo('Transport', Icons.directions_bus, Color(0xFF29B6F6)),
  CategoryInfo('Bills', Icons.receipt_long, Color(0xFF6C4CF1)),
  CategoryInfo('Shopping', Icons.shopping_bag, Color(0xFFEC407A)),
  CategoryInfo('Health', Icons.favorite, Color(0xFF26A69A)),
  CategoryInfo('Education', Icons.school, Color(0xFFFFB300)),
  CategoryInfo('Other', Icons.more_horiz, Color(0xFF8D8D9B)),
];

const List<CategoryInfo> incomeCategories = [
  CategoryInfo('Salary', Icons.payments, Color(0xFF2E9E5B)),
  CategoryInfo('Allowance', Icons.account_balance_wallet, Color(0xFF42A5F5)),
  CategoryInfo('Freelance', Icons.laptop_mac, Color(0xFFAB47BC)),
  CategoryInfo('Other Income', Icons.savings, Color(0xFF8D8D9B)),
];

CategoryInfo categoryOf(String name) {
  for (final c in [...expenseCategories, ...incomeCategories]) {
    if (c.name == name) return c;
  }
  return expenseCategories.last;
}

class SpendingPlan {
  final SpendingPeriod period;
  final int totalCentavos;
  final Map<String, int> categoryLimitsCentavos;

  SpendingPlan({
    required this.period,
    required this.totalCentavos,
    required Map<String, int> categoryLimitsCentavos,
  }) : categoryLimitsCentavos =
            Map<String, int>.unmodifiable(categoryLimitsCentavos);
}

class PasswordRequirement {
  final String label;
  final bool met;

  const PasswordRequirement(this.label, this.met);
}

List<PasswordRequirement> passwordRequirements(String password) => [
      PasswordRequirement('At least 8 characters', password.length >= 8),
      PasswordRequirement(
        'One uppercase letter',
        RegExp(r'[A-Z]').hasMatch(password),
      ),
      PasswordRequirement(
        'One lowercase letter',
        RegExp(r'[a-z]').hasMatch(password),
      ),
      PasswordRequirement('One number', RegExp(r'[0-9]').hasMatch(password)),
      PasswordRequirement(
        'One symbol',
        RegExp(r'[^A-Za-z0-9\s]').hasMatch(password),
      ),
    ];

bool isValidAccountPassword(String password) =>
    passwordRequirements(password).every((requirement) => requirement.met);

class Transaction {
  int id; // 0 = not saved yet, the database hands out the real id
  String title;
  String category;
  double amount;
  TxType type;
  DateTime date;
  String note;

  Transaction({
    this.id = 0,
    required this.title,
    required this.category,
    required this.amount,
    required this.type,
    required this.date,
    this.note = '',
  });

  Map<String, Object?> toMap({bool withId = false}) => {
        if (withId) 'id': id,
        'title': title,
        'category': category,
        'amount_centavos': _amountToCentavos(amount),
        'type': type.index,
        'date': date.millisecondsSinceEpoch,
        'note': note,
      };

  factory Transaction.fromMap(Map<String, Object?> m) => Transaction(
        id: m['id'] as int,
        title: m['title'] as String,
        category: m['category'] as String,
        amount: (m['amount_centavos'] as num).toInt() / 100,
        type: TxType.values[m['type'] as int],
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
        note: (m['note'] as String?) ?? '',
      );
}

enum RecurrenceFrequency { weekly, monthly }

class RecurringItem {
  int id;
  String title;
  String category;
  int amountCentavos;
  TxType type;
  RecurrenceFrequency frequency;
  DateTime dueDate;
  int reminderHour;
  int reminderMinute;
  String note;

  RecurringItem({
    this.id = 0,
    required this.title,
    required this.category,
    required this.amountCentavos,
    required this.type,
    required this.frequency,
    required this.dueDate,
    this.reminderHour = 9,
    this.reminderMinute = 0,
    this.note = '',
  });

  Map<String, Object?> toMap({bool withId = false}) => {
        if (withId) 'id': id,
        'title': title,
        'category': category,
        'amount_centavos': amountCentavos,
        'type': type.index,
        'frequency': frequency.index,
        'due_date': dueDate.millisecondsSinceEpoch,
        'reminder_hour': reminderHour,
        'reminder_minute': reminderMinute,
        'note': note,
      };

  factory RecurringItem.fromMap(Map<String, Object?> row) => RecurringItem(
        id: row['id'] as int,
        title: row['title'] as String,
        category: row['category'] as String,
        amountCentavos: row['amount_centavos'] as int,
        type: TxType.values[row['type'] as int],
        frequency: RecurrenceFrequency.values[row['frequency'] as int],
        dueDate: DateTime.fromMillisecondsSinceEpoch(row['due_date'] as int),
        reminderHour: row['reminder_hour'] as int,
        reminderMinute: row['reminder_minute'] as int,
        note: (row['note'] as String?) ?? '',
      );

  void validate() {
    if (title.trim().isEmpty || category.trim().isEmpty) {
      throw ArgumentError('Recurring item title and category are required.');
    }
    if (amountCentavos <= 0 || amountCentavos > _maxCentavos) {
      throw ArgumentError.value(amountCentavos, 'amountCentavos');
    }
    if (reminderHour < 0 ||
        reminderHour > 23 ||
        reminderMinute < 0 ||
        reminderMinute > 59) {
      throw ArgumentError('Reminder time is invalid.');
    }
    if (frequency == RecurrenceFrequency.monthly && dueDate.day > 28) {
      throw ArgumentError(
        'Monthly reminders must be scheduled on days 1 through 28.',
      );
    }
  }
}

DateTime nextRecurringDate(RecurringItem item, DateTime now) {
  var next = DateTime(
    item.dueDate.year,
    item.dueDate.month,
    item.dueDate.day,
    item.reminderHour,
    item.reminderMinute,
  );
  while (!next.isAfter(now)) {
    next = item.frequency == RecurrenceFrequency.weekly
        ? DateTime(
            next.year,
            next.month,
            next.day + 7,
            item.reminderHour,
            item.reminderMinute,
          )
        : DateTime(
            next.year,
            next.month + 1,
            item.dueDate.day,
            item.reminderHour,
            item.reminderMinute,
          );
  }
  return next;
}

class ReminderService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<bool> initialize() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    timezone_data.initializeTimeZones();
    try {
      final localTimezone = await FlutterTimezone.getLocalTimezone();
      timezone.setLocalLocation(timezone.getLocation(localTimezone.identifier));
      _initialized = await _plugin.initialize(
            settings: const InitializationSettings(
              android: AndroidInitializationSettings('ic_stat_pennywise'),
            ),
          ) ??
          false;
      return _initialized;
    } on PlatformException catch (exception, stackTrace) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: exception,
        stack: stackTrace,
        library: 'local reminders',
      ));
      return false;
    } on timezone.LocationNotFoundException catch (exception, stackTrace) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: exception,
        stack: stackTrace,
        library: 'local reminders',
      ));
      return false;
    }
  }

  Future<bool> requestPermission() async {
    if (!_initialized) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? true;
    } on PlatformException catch (exception, stackTrace) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: exception,
        stack: stackTrace,
        library: 'local reminder permission',
      ));
      return false;
    }
  }

  Future<bool> scheduleRecurring(List<RecurringItem> items) async {
    if (!_initialized) return false;
    try {
      await _plugin.cancelAll();
      for (final item in items) {
        item.validate();
        final scheduledDate = nextRecurringDate(item, DateTime.now());
        await _plugin.zonedSchedule(
          id: item.id,
          title: item.title,
          body: 'Your ${item.frequency.name} reminder is due.',
          scheduledDate:
              timezone.TZDateTime.from(scheduledDate, timezone.local),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'pennywise_recurring_reminders',
              'Recurring reminders',
              channelDescription: 'Reminders for recurring bills and income.',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: item.frequency == RecurrenceFrequency.weekly
              ? DateTimeComponents.dayOfWeekAndTime
              : DateTimeComponents.dayOfMonthAndTime,
          payload: item.id.toString(),
        );
      }
      return true;
    } on PlatformException catch (exception, stackTrace) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: exception,
        stack: stackTrace,
        library: 'local reminder scheduling',
      ));
      await _cancelAfterFailure();
      return false;
    }
  }

  Future<bool> cancelAll() async {
    if (!_initialized) return false;
    try {
      await _plugin.cancelAll();
      return true;
    } on PlatformException catch (exception, stackTrace) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: exception,
        stack: stackTrace,
        library: 'local reminder cancellation',
      ));
      return false;
    }
  }

  Future<void> _cancelAfterFailure() async {
    try {
      await _plugin.cancelAll();
    } on PlatformException catch (exception, stackTrace) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: exception,
        stack: stackTrace,
        library: 'local reminder cleanup',
      ));
    }
  }
}

final ReminderService reminderService = ReminderService();

const int _centavosPerPeso = 100;
const int _maxCentavos = 9007199254740991;
const int _defaultBudgetCentavos = 1000000;

int? parseAmountCentavos(String input) {
  final value = input.trim();
  if (!RegExp(r'^(?:\d+|\d{1,3}(?:,\d{3})+)(?:\.\d{1,2})?$').hasMatch(value)) {
    return null;
  }
  final parts = value.replaceAll(',', '').split('.');
  final pesos = BigInt.tryParse(parts.first);
  if (pesos == null) return null;
  final centavos = pesos * BigInt.from(_centavosPerPeso) +
      BigInt.from(
        parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0')),
      );
  if (centavos <= BigInt.zero || centavos > BigInt.from(_maxCentavos)) {
    return null;
  }
  return centavos.toInt();
}

int _amountToCentavos(double amount) {
  final scaled = amount * _centavosPerPeso;
  if (!amount.isFinite ||
      amount <= 0 ||
      !scaled.isFinite ||
      scaled > _maxCentavos ||
      scaled.round() <= 0) {
    throw ArgumentError.value(
        amount, 'amount', 'Must be a valid positive amount.');
  }
  return scaled.round();
}

int _legacyBudgetToCentavos(String value) {
  final amount = double.tryParse(value);
  final scaled = amount == null ? double.nan : amount * _centavosPerPeso;
  if (!scaled.isFinite || scaled <= 0 || scaled > _maxCentavos) {
    debugPrint(
        'Invalid saved budget replaced with the default during migration.');
    return _defaultBudgetCentavos;
  }
  return scaled.round();
}

List<Transaction> filterTransactionsForMonth(
  Iterable<Transaction> transactions,
  DateTime month,
) =>
    transactions
        .where((t) => t.date.year == month.year && t.date.month == month.month)
        .toList();

double totalForMonth(
  Iterable<Transaction> transactions,
  DateTime month,
  TxType type,
) =>
    filterTransactionsForMonth(transactions, month)
        .where((t) => t.type == type)
        .fold(0.0, (total, t) => total + t.amount);

DateTime spendingPeriodStart(SpendingPeriod period, DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return switch (period) {
    SpendingPeriod.daily => day,
    SpendingPeriod.weekly => day.subtract(Duration(days: day.weekday - 1)),
    SpendingPeriod.monthly => DateTime(date.year, date.month),
  };
}

DateTime spendingPeriodEnd(SpendingPeriod period, DateTime date) {
  final start = spendingPeriodStart(period, date);
  return switch (period) {
    SpendingPeriod.daily => start.add(const Duration(days: 1)),
    SpendingPeriod.weekly => start.add(const Duration(days: 7)),
    SpendingPeriod.monthly => DateTime(start.year, start.month + 1),
  };
}

List<Transaction> transactionsForSpendingPeriod(
  Iterable<Transaction> transactions,
  SpendingPeriod period,
  DateTime date,
) {
  final start = spendingPeriodStart(period, date);
  final end = spendingPeriodEnd(period, date);
  return transactions
      .where((transaction) =>
          !transaction.date.isBefore(start) && transaction.date.isBefore(end))
      .toList();
}

int totalExpensesForSpendingPeriod(
  Iterable<Transaction> transactions,
  SpendingPeriod period,
  DateTime date,
) =>
    transactionsForSpendingPeriod(transactions, period, date)
        .where((transaction) => transaction.type == TxType.expense)
        .fold(
            0,
            (total, transaction) =>
                total + _amountToCentavos(transaction.amount));

Map<String, int> categoryExpensesForSpendingPeriod(
  Iterable<Transaction> transactions,
  SpendingPeriod period,
  DateTime date,
) {
  final totals = <String, int>{};
  for (final transaction
      in transactionsForSpendingPeriod(transactions, period, date)) {
    if (transaction.type != TxType.expense) continue;
    totals[transaction.category] = (totals[transaction.category] ?? 0) +
        _amountToCentavos(transaction.amount);
  }
  return totals;
}

// ============================================================
// LOCAL DATABASE (SQLite through sqflite)
// ============================================================
class LocalDb {
  LocalDb._();
  static Database? _db;

  static Future<void> _migrateMoneyToCentavos(DatabaseExecutor db) async {
    final budgets = await db.query(
      'settings',
      columns: ['key', 'value'],
      where: "key = ? OR key LIKE ?",
      whereArgs: ['budget', 'account.%.budget'],
    );
    for (final budget in budgets) {
      await db.update(
        'settings',
        {
          'value':
              _legacyBudgetToCentavos(budget['value'] as String).toString(),
        },
        where: 'key = ?',
        whereArgs: [budget['key']],
      );
    }

    await db.execute('DROP INDEX IF EXISTS transactions_account_id');
    await db.execute('ALTER TABLE transactions RENAME TO transactions_legacy');
    await db.execute('''
      CREATE TABLE transactions_centavos(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_id INTEGER,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        amount_centavos INTEGER NOT NULL,
        type INTEGER NOT NULL,
        date INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      INSERT INTO transactions_centavos(
        id, account_id, title, category, amount_centavos, type, date, note
      )
      SELECT id, account_id, title, category,
        CAST(ROUND(amount * 100) AS INTEGER), type, date, note
      FROM transactions_legacy
    ''');
    await db.execute('DROP TABLE transactions_legacy');
    await db
        .execute('ALTER TABLE transactions_centavos RENAME TO transactions');
    await db.execute(
        'CREATE INDEX transactions_account_id ON transactions(account_id)');
  }

  static Future<void> _createAccountsTable(DatabaseExecutor db) =>
      db.execute('''
        CREATE TABLE accounts(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          email TEXT NOT NULL COLLATE NOCASE UNIQUE,
          name TEXT NOT NULL,
          password_salt TEXT NOT NULL,
          password_hash TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )
      ''');

  static Future<void> _createRecurringTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE recurring_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        amount_centavos INTEGER NOT NULL,
        type INTEGER NOT NULL,
        frequency INTEGER NOT NULL,
        due_date INTEGER NOT NULL,
        reminder_hour INTEGER NOT NULL,
        reminder_minute INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute(
      'CREATE INDEX recurring_items_account_id '
      'ON recurring_items(account_id)',
    );
  }

  static Future<void> _createSpendingPlanTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE spending_plans(
        account_id INTEGER NOT NULL,
        period INTEGER NOT NULL,
        total_centavos INTEGER NOT NULL,
        PRIMARY KEY(account_id, period)
      )
    ''');
    await db.execute('''
      CREATE TABLE spending_plan_categories(
        account_id INTEGER NOT NULL,
        period INTEGER NOT NULL,
        category TEXT NOT NULL,
        limit_centavos INTEGER NOT NULL,
        PRIMARY KEY(account_id, period, category)
      )
    ''');
  }

  static Future<Database> open() async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, 'pennywise.db'),
      version: 5,
      onCreate: (db, version) async {
        await _createAccountsTable(db);
        await db.execute('''
          CREATE TABLE transactions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            account_id INTEGER,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            amount_centavos INTEGER NOT NULL,
            type INTEGER NOT NULL,
            date INTEGER NOT NULL,
            note TEXT NOT NULL DEFAULT ''
          )
        ''');
        await db.execute(
            'CREATE INDEX transactions_account_id ON transactions(account_id)');
        await db.execute('''
          CREATE TABLE settings(
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await _createRecurringTable(db);
        await _createSpendingPlanTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createAccountsTable(db);
          await db.execute(
              'ALTER TABLE transactions ADD COLUMN account_id INTEGER');
          await db.execute(
              'CREATE INDEX transactions_account_id ON transactions(account_id)');
        }
        if (oldVersion < 3) {
          await _migrateMoneyToCentavos(db);
        }
        if (oldVersion < 4) {
          await _createRecurringTable(db);
        }
        if (oldVersion < 5) {
          await _createSpendingPlanTables(db);
        }
      },
    );
    return _db!;
  }

  static Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null) await db.close();
  }
}

const int _passwordHashIterations = 210000;
final Pbkdf2 _passwordKdf = Pbkdf2(
  macAlgorithm: Hmac.sha256(),
  iterations: _passwordHashIterations,
  bits: 256,
);
final math.Random _secureRandom = math.Random.secure();

List<int> _newPasswordSalt() =>
    List<int>.generate(16, (_) => _secureRandom.nextInt(256));

Future<String> _hashPassword(String password, List<int> salt) async {
  final key = await _passwordKdf.deriveKeyFromPassword(
    password: password,
    nonce: salt,
  );
  return base64Encode(await key.extractBytes());
}

Future<bool> _verifyPassword(
  String password,
  List<int> salt,
  String expectedHash,
) async {
  final actual = base64Decode(await _hashPassword(password, salt));
  final expected = base64Decode(expectedHash);
  if (actual.length != expected.length) return false;

  var difference = 0;
  for (var i = 0; i < actual.length; i++) {
    difference |= actual[i] ^ expected[i];
  }
  return difference == 0;
}

// ============================================================
// APP STATE (backed by the database above)
// ============================================================
class AppState extends ChangeNotifier {
  final List<Transaction> _items = [];
  final List<RecurringItem> _recurringItems = [];
  final Map<SpendingPeriod, SpendingPlan> _spendingPlans = {};
  int? _activeAccountId;
  bool hasUnassignedTransactions = false;

  double monthlyBudget = 10000;
  bool darkMode = false;
  bool notifications = false;
  bool remember = true;
  bool loggedIn = false;
  String userName = '';
  String email = '';

  String get firstName {
    final parts = userName.trim().split(RegExp(r'\s+'));
    return parts.first.isEmpty ? 'there' : parts.first;
  }

  String get initial => firstName.isEmpty ? '?' : firstName[0].toUpperCase();

  // ---------- loading ----------
  Future<void> load() async {
    final db = await LocalDb.open();

    final rows = await db.query('settings');
    final settings = {
      for (final r in rows) r['key'] as String: r['value'] as String,
    };
    email = settings['email'] ?? email;
    userName = settings['name'] ?? userName;
    remember = settings['remember'] != '0';
    loggedIn = false;
    _activeAccountId = null;

    final storedId = int.tryParse(settings['activeAccountId'] ?? '');
    if (storedId != null) {
      final accounts = await db.query(
        'accounts',
        where: 'id = ?',
        whereArgs: [storedId],
        limit: 1,
      );
      if (accounts.isNotEmpty) {
        email = accounts.first['email'] as String;
        userName = accounts.first['name'] as String;
        if (remember && settings['loggedIn'] == '1') {
          _activeAccountId = storedId;
          loggedIn = true;
          await _loadAccountSettings();
          await _reloadItems();
          await _reloadRecurringItems();
          return;
        }
      }
    }

    final unassigned = await db.query(
      'transactions',
      columns: ['id'],
      where: 'account_id IS NULL',
      limit: 1,
    );
    hasUnassignedTransactions = unassigned.isNotEmpty;
  }

  Future<void> _loadAccountSettings() async {
    final id = _requireAccountId;
    final db = await LocalDb.open();
    final rows = await db.query(
      'settings',
      where: 'key IN (?, ?, ?, ?)',
      whereArgs: [
        _accountSettingKey(id, 'budget'),
        _accountSettingKey(id, 'dark'),
        _accountSettingKey(id, 'notif'),
        _accountSettingKey(id, 'name'),
      ],
    );
    final settings = {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
    final budgetCentavos =
        int.tryParse(settings[_accountSettingKey(id, 'budget')] ?? '');
    monthlyBudget = budgetCentavos == null ||
            budgetCentavos <= 0 ||
            budgetCentavos > _maxCentavos
        ? _defaultBudgetCentavos / _centavosPerPeso
        : budgetCentavos / _centavosPerPeso;
    darkMode = settings[_accountSettingKey(id, 'dark')] == '1';
    notifications = settings[_accountSettingKey(id, 'notif')] == '1';
    userName = settings[_accountSettingKey(id, 'name')] ?? userName;
    _spendingPlans.clear();
    final planRows = await db.query(
      'spending_plans',
      where: 'account_id = ?',
      whereArgs: [id],
    );
    for (final row in planRows) {
      final periodIndex = row['period'] as int;
      if (periodIndex < 0 || periodIndex >= SpendingPeriod.values.length) {
        throw StateError('A saved spending plan has an invalid period.');
      }
      final period = SpendingPeriod.values[periodIndex];
      final categoryRows = await db.query(
        'spending_plan_categories',
        where: 'account_id = ? AND period = ?',
        whereArgs: [id, periodIndex],
      );
      _spendingPlans[period] = SpendingPlan(
        period: period,
        totalCentavos: row['total_centavos'] as int,
        categoryLimitsCentavos: {
          for (final category in categoryRows)
            category['category'] as String: category['limit_centavos'] as int,
        },
      );
    }
  }

  Future<void> _reloadItems() async {
    final id = _requireAccountId;
    final db = await LocalDb.open();
    final rows = await db.query(
      'transactions',
      where: 'account_id = ?',
      whereArgs: [id],
    );
    _items
      ..clear()
      ..addAll(rows.map(Transaction.fromMap));
    notifyListeners();
  }

  Future<void> _reloadRecurringItems() async {
    final id = _requireAccountId;
    final db = await LocalDb.open();
    final rows = await db.query(
      'recurring_items',
      where: 'account_id = ?',
      whereArgs: [id],
      orderBy: 'due_date',
    );
    _recurringItems
      ..clear()
      ..addAll(rows.map(RecurringItem.fromMap));
    notifyListeners();
  }

  DateTime _daysAgo(int n) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).subtract(Duration(days: n));
  }

  Future<void> _insertSamples(DatabaseExecutor db, int accountId) async {
    final samples = [
      Transaction(
          title: 'Monthly Salary',
          category: 'Salary',
          amount: 25000,
          type: TxType.income,
          date: _daysAgo(6)),
      Transaction(
          title: 'Internet Bill',
          category: 'Bills',
          amount: 1299,
          type: TxType.expense,
          date: _daysAgo(5)),
      Transaction(
          title: 'Groceries',
          category: 'Food',
          amount: 850,
          type: TxType.expense,
          date: _daysAgo(2),
          note: 'Weekly supplies'),
      Transaction(
          title: 'Jeepney Fare',
          category: 'Transport',
          amount: 120,
          type: TxType.expense,
          date: _daysAgo(1)),
      Transaction(
          title: 'Coffee',
          category: 'Food',
          amount: 160,
          type: TxType.expense,
          date: _daysAgo(1)),
    ];
    final batch = db.batch();
    for (final t in samples) {
      batch.insert('transactions', {
        ...t.toMap(),
        'account_id': accountId,
      });
    }
    await batch.commit(noResult: true);
  }

  int get _requireAccountId {
    final id = _activeAccountId;
    if (id == null || !loggedIn) {
      throw StateError('A local account must be signed in.');
    }
    return id;
  }

  String _accountSettingKey(int id, String key) => 'account.$id.$key';

  Future<void> _writeSetting(String key, String value) async {
    final db = await LocalDb.open();
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _putAccountSetting(String key, String value) =>
      _writeSetting(_accountSettingKey(_requireAccountId, key), value);

  Future<void> _putSessionSetting(String key, String value) =>
      _writeSetting(key, value);

  // ---------- transactions ----------
  Future<void> addTransaction(
    String title,
    String category,
    int amountCentavos,
    TxType type,
    DateTime date, {
    String note = '',
  }) async {
    if (title.trim().isEmpty || category.trim().isEmpty) {
      throw ArgumentError('Transaction title and category are required.');
    }
    if (amountCentavos <= 0 || amountCentavos > _maxCentavos) {
      throw ArgumentError.value(
        amountCentavos,
        'amountCentavos',
        'Must be a valid positive amount.',
      );
    }
    final accountId = _requireAccountId;
    final db = await LocalDb.open();
    final t = Transaction(
      title: title,
      category: category,
      amount: amountCentavos / _centavosPerPeso,
      type: type,
      date: date,
      note: note,
    );
    t.id = await db.insert('transactions', {
      ...t.toMap(),
      'account_id': accountId,
    });
    _items.add(t);
    notifyListeners();
  }

  // Persist the replacement before changing the in-memory transaction.
  Future<void> updateTransaction(Transaction t) async {
    final accountId = _requireAccountId;
    if (t.title.trim().isEmpty || t.category.trim().isEmpty) {
      throw ArgumentError('Transaction title and category are required.');
    }
    _amountToCentavos(t.amount);
    final db = await LocalDb.open();
    final updated = await db.update(
      'transactions',
      t.toMap(),
      where: 'id = ? AND account_id = ?',
      whereArgs: [t.id, accountId],
    );
    if (updated != 1) {
      throw StateError('The transaction no longer exists in this account.');
    }
    final index = _items.indexWhere((item) => item.id == t.id);
    if (index >= 0) _items[index] = t;
    notifyListeners();
  }

  Future<void> remove(Transaction t) async {
    final accountId = _requireAccountId;
    final db = await LocalDb.open();
    final deleted = await db.delete(
      'transactions',
      where: 'id = ? AND account_id = ?',
      whereArgs: [t.id, accountId],
    );
    if (deleted == 0) {
      throw StateError('The transaction no longer exists in this account.');
    }
    _items.removeWhere((x) => x.id == t.id);
    notifyListeners();
  }

  // used by the UNDO button on the snackbar
  Future<void> restore(Transaction t) async {
    final accountId = _requireAccountId;
    final db = await LocalDb.open();
    await db.insert(
      'transactions',
      {
        ...t.toMap(withId: true),
        'account_id': accountId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _items.removeWhere((item) => item.id == t.id);
    _items.add(t);
    notifyListeners();
  }

  Future<void> resetSample() async {
    final accountId = _requireAccountId;
    final db = await LocalDb.open();
    final resetBudgetCentavos =
        _spendingPlans[SpendingPeriod.monthly]?.totalCentavos ??
            _defaultBudgetCentavos;
    await db.transaction((txn) async {
      await txn.delete(
        'transactions',
        where: 'account_id = ?',
        whereArgs: [accountId],
      );
      await _insertSamples(txn, accountId);
      await txn.insert(
        'settings',
        {
          'key': _accountSettingKey(accountId, 'budget'),
          'value': resetBudgetCentavos.toString(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    monthlyBudget = resetBudgetCentavos / _centavosPerPeso;
    await _reloadItems();
  }

  Future<void> addRecurringItem(RecurringItem item) async {
    item.validate();
    final accountId = _requireAccountId;
    final db = await LocalDb.open();
    item.id = await db.insert('recurring_items', {
      ...item.toMap(),
      'account_id': accountId,
    });
    _recurringItems.add(item);
    _recurringItems.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    notifyListeners();
  }

  Future<void> updateRecurringItem(RecurringItem item) async {
    item.validate();
    final accountId = _requireAccountId;
    final db = await LocalDb.open();
    final updated = await db.update(
      'recurring_items',
      item.toMap(),
      where: 'id = ? AND account_id = ?',
      whereArgs: [item.id, accountId],
    );
    if (updated != 1) {
      throw StateError('The recurring item no longer exists in this account.');
    }
    final index = _recurringItems.indexWhere((saved) => saved.id == item.id);
    if (index >= 0) _recurringItems[index] = item;
    _recurringItems.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    notifyListeners();
  }

  Future<void> removeRecurringItem(RecurringItem item) async {
    final accountId = _requireAccountId;
    final db = await LocalDb.open();
    final deleted = await db.delete(
      'recurring_items',
      where: 'id = ? AND account_id = ?',
      whereArgs: [item.id, accountId],
    );
    if (deleted == 0) {
      throw StateError('The recurring item no longer exists in this account.');
    }
    _recurringItems.removeWhere((saved) => saved.id == item.id);
    notifyListeners();
  }

  Future<bool> syncRecurringReminders() {
    if (!loggedIn || !notifications) return reminderService.cancelAll();
    return reminderService.scheduleRecurring(_recurringItems);
  }

  // ---------- settings ----------
  Future<void> setBudget(double v) async {
    final centavos = _amountToCentavos(v);
    final monthlyPlan = _spendingPlans[SpendingPeriod.monthly];
    if (monthlyPlan != null) {
      await saveSpendingPlan(
        period: SpendingPeriod.monthly,
        totalCentavos: centavos,
        categoryLimitsCentavos: monthlyPlan.categoryLimitsCentavos,
      );
      return;
    }
    await _putAccountSetting('budget', centavos.toString());
    monthlyBudget = centavos / _centavosPerPeso;
    notifyListeners();
  }

  Future<void> setDarkMode(bool v) async {
    await _putAccountSetting('dark', v ? '1' : '0');
    darkMode = v;
    notifyListeners();
  }

  Future<bool> setNotifications(bool v) async {
    if (v && !await reminderService.requestPermission()) return false;
    await _putAccountSetting('notif', v ? '1' : '0');
    notifications = v;
    notifyListeners();
    final synced = v
        ? await reminderService.scheduleRecurring(_recurringItems)
        : await reminderService.cancelAll();
    if (!synced && v) {
      await _putAccountSetting('notif', '0');
      notifications = false;
      notifyListeners();
    }
    return synced;
  }

  Future<void> setName(String v) async {
    final accountId = _requireAccountId;
    final name = v.trim();
    if (name.isEmpty) throw ArgumentError.value(v, 'name', 'Cannot be empty.');
    final db = await LocalDb.open();
    await db.transaction((txn) async {
      await txn.update(
        'accounts',
        {'name': name},
        where: 'id = ?',
        whereArgs: [accountId],
      );
      await txn.insert(
        'settings',
        {
          'key': _accountSettingKey(accountId, 'name'),
          'value': name,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    userName = name;
    notifyListeners();
  }

  Future<String?> createLocalAccount({
    required String name,
    required String email,
    required String password,
    required bool remember,
  }) async {
    if (!isValidAccountPassword(password)) {
      return 'Password does not meet all security requirements.';
    }
    final db = await LocalDb.open();
    final normalizedEmail = email.trim().toLowerCase();
    final existing = await db.query(
      'accounts',
      columns: ['id'],
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return 'An account with this email already exists on this device.';
    }

    final salt = _newPasswordSalt();
    final hash = await _hashPassword(password, salt);
    final accountCount = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM accounts')) ??
        0;
    final accountName = name.trim();
    final accountId = await db.transaction<int>((txn) async {
      final id = await txn.insert('accounts', {
        'email': normalizedEmail,
        'name': accountName,
        'password_salt': base64Encode(salt),
        'password_hash': hash,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

      final legacyRows = await txn.query(
        'transactions',
        columns: ['id'],
        where: 'account_id IS NULL',
        limit: 1,
      );
      if (legacyRows.isNotEmpty) {
        await txn.update(
          'transactions',
          {'account_id': id},
          where: 'account_id IS NULL',
        );
      }

      final oldSettings = await txn.query(
        'settings',
        where: 'key IN (?, ?, ?)',
        whereArgs: ['budget', 'dark', 'notif'],
      );
      for (final setting in oldSettings) {
        await txn.insert(
          'settings',
          {
            'key': _accountSettingKey(id, setting['key'] as String),
            'value': setting['value'],
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      final seeded = await txn.query(
        'settings',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: ['seeded'],
        limit: 1,
      );
      if (accountCount == 0 &&
          legacyRows.isEmpty &&
          (seeded.isEmpty || seeded.first['value'] != '1')) {
        await _insertSamples(txn, id);
      }
      return id;
    });

    _activeAccountId = accountId;
    this.email = normalizedEmail;
    userName = accountName;
    this.remember = remember;
    loggedIn = true;
    hasUnassignedTransactions = false;
    await _loadAccountSettings();
    await _putSessionSetting('email', normalizedEmail);
    await _putSessionSetting('activeAccountId', accountId.toString());
    await _putSessionSetting('remember', remember ? '1' : '0');
    await _putSessionSetting('loggedIn', remember ? '1' : '0');
    await _reloadItems();
    await _reloadRecurringItems();
    return null;
  }

  Future<String?> signIn({
    required String email,
    required String password,
    required bool remember,
  }) async {
    final db = await LocalDb.open();
    final normalizedEmail = email.trim().toLowerCase();
    final accounts = await db.query(
      'accounts',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    if (accounts.isEmpty) {
      return 'No local account exists for this email. Create one first.';
    }

    final account = accounts.first;
    final validPassword = await _verifyPassword(
      password,
      base64Decode(account['password_salt'] as String),
      account['password_hash'] as String,
    );
    if (!validPassword) return 'Email or password is incorrect.';

    _activeAccountId = account['id'] as int;
    this.email = normalizedEmail;
    userName = account['name'] as String;
    this.remember = remember;
    loggedIn = true;
    await _loadAccountSettings();
    await _putSessionSetting('email', normalizedEmail);
    await _putSessionSetting('activeAccountId', _activeAccountId.toString());
    await _putSessionSetting('remember', remember ? '1' : '0');
    await _putSessionSetting('loggedIn', remember ? '1' : '0');
    await _reloadItems();
    await _reloadRecurringItems();
    return null;
  }

  Future<void> signOut() async {
    await _putSessionSetting('loggedIn', '0');
    loggedIn = false;
    _activeAccountId = null;
    _items.clear();
    _recurringItems.clear();
    _spendingPlans.clear();
    notifyListeners();
  }

  Map<SpendingPeriod, SpendingPlan> get spendingPlans =>
      Map<SpendingPeriod, SpendingPlan>.unmodifiable(_spendingPlans);

  SpendingPlan? spendingPlanFor(SpendingPeriod period) =>
      _spendingPlans[period];

  Future<void> saveSpendingPlan({
    required SpendingPeriod period,
    required int totalCentavos,
    required Map<String, int> categoryLimitsCentavos,
  }) async {
    if (totalCentavos <= 0 || totalCentavos > _maxCentavos) {
      throw ArgumentError.value(
        totalCentavos,
        'totalCentavos',
        'Must be a valid positive amount.',
      );
    }
    final validCategories = expenseCategories.map((category) => category.name);
    var allocatedCentavos = 0;
    for (final entry in categoryLimitsCentavos.entries) {
      if (!validCategories.contains(entry.key) ||
          entry.value <= 0 ||
          entry.value > _maxCentavos) {
        throw ArgumentError('Spending plan category limits are invalid.');
      }
      allocatedCentavos += entry.value;
    }
    if (allocatedCentavos > totalCentavos) {
      throw ArgumentError('Category limits cannot exceed the total limit.');
    }

    final accountId = _requireAccountId;
    final db = await LocalDb.open();
    await db.transaction((txn) async {
      await txn.insert(
        'spending_plans',
        {
          'account_id': accountId,
          'period': period.index,
          'total_centavos': totalCentavos,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete(
        'spending_plan_categories',
        where: 'account_id = ? AND period = ?',
        whereArgs: [accountId, period.index],
      );
      for (final entry in categoryLimitsCentavos.entries) {
        await txn.insert('spending_plan_categories', {
          'account_id': accountId,
          'period': period.index,
          'category': entry.key,
          'limit_centavos': entry.value,
        });
      }
      if (period == SpendingPeriod.monthly) {
        await txn.insert(
          'settings',
          {
            'key': _accountSettingKey(accountId, 'budget'),
            'value': totalCentavos.toString(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });

    _spendingPlans[period] = SpendingPlan(
      period: period,
      totalCentavos: totalCentavos,
      categoryLimitsCentavos: categoryLimitsCentavos,
    );
    if (period == SpendingPeriod.monthly) {
      monthlyBudget = totalCentavos / _centavosPerPeso;
    }
    notifyListeners();
  }

  Future<void> removeSpendingPlan(SpendingPeriod period) async {
    final accountId = _requireAccountId;
    final db = await LocalDb.open();
    await db.transaction((txn) async {
      await txn.delete(
        'spending_plan_categories',
        where: 'account_id = ? AND period = ?',
        whereArgs: [accountId, period.index],
      );
      await txn.delete(
        'spending_plans',
        where: 'account_id = ? AND period = ?',
        whereArgs: [accountId, period.index],
      );
    });
    _spendingPlans.remove(period);
    notifyListeners();
  }

  // ---------- read-only numbers ----------
  // Newest first (by date, then by order added)
  List<Transaction> get sorted {
    final list = [..._items];
    list.sort((a, b) {
      final c = b.date.compareTo(a.date);
      return c != 0 ? c : b.id.compareTo(a.id);
    });
    return list;
  }

  int get count => _items.length;

  List<RecurringItem> get recurringItems =>
      List<RecurringItem>.unmodifiable(_recurringItems);

  List<Transaction> transactionsForMonth(DateTime month) =>
      filterTransactionsForMonth(_items, month);

  double incomeForMonth(DateTime month) =>
      totalForMonth(_items, month, TxType.income);

  double expensesForMonth(DateTime month) =>
      totalForMonth(_items, month, TxType.expense);

  double get currentMonthExpenses => expensesForMonth(DateTime.now());

  int expensesForPeriodCentavos(SpendingPeriod period, DateTime date) =>
      totalExpensesForSpendingPeriod(_items, period, date);

  Map<String, int> categoryExpensesForPeriodCentavos(
    SpendingPeriod period,
    DateTime date,
  ) =>
      categoryExpensesForSpendingPeriod(_items, period, date);

  double get totalIncome => _items
      .where((t) => t.type == TxType.income)
      .fold(0.0, (s, t) => s + t.amount);

  double get totalExpenses => _items
      .where((t) => t.type == TxType.expense)
      .fold(0.0, (s, t) => s + t.amount);

  double get balance => totalIncome - totalExpenses;

  double get savingsRate =>
      totalIncome <= 0 ? 0 : math.max(0, (balance / totalIncome) * 100);

  double get budgetUsed =>
      monthlyBudget <= 0 ? 0 : currentMonthExpenses / monthlyBudget;

  Map<String, double> expenseByCategoryForMonth(DateTime month) {
    final map = <String, double>{};
    for (final t in transactionsForMonth(month)) {
      if (t.type != TxType.expense) continue;
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }

  Map<String, int> expenseCountByCategoryForMonth(DateTime month) {
    final map = <String, int>{};
    for (final t in transactionsForMonth(month)) {
      if (t.type != TxType.expense) continue;
      map[t.category] = (map[t.category] ?? 0) + 1;
    }
    return map;
  }

  Map<String, double> get expenseByCategory {
    final map = <String, double>{};
    for (final t in _items.where((t) => t.type == TxType.expense)) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }

  Map<String, int> get expenseCountByCategory {
    final map = <String, int>{};
    for (final t in _items.where((t) => t.type == TxType.expense)) {
      map[t.category] = (map[t.category] ?? 0) + 1;
    }
    return map;
  }
}

final AppState appState = AppState();
