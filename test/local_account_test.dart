import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pennywise/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  late Directory testDirectory;
  late String databasePath;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDirectory =
        await Directory.systemTemp.createTemp('pennywise_local_accounts_');
    await databaseFactory.setDatabasesPath(testDirectory.path);
    databasePath = p.join(testDirectory.path, 'pennywise.db');
  });

  setUp(() async {
    await LocalDb.close();
    if (await databaseFactory.databaseExists(databasePath)) {
      await databaseFactory.deleteDatabase(databasePath);
    }
  });

  tearDownAll(() async {
    await LocalDb.close();
    await testDirectory.delete(recursive: true);
  });

  test('accounts authenticate and keep their transactions and settings apart',
      () async {
    final alice = AppState();
    await alice.load();
    expect(
      await alice.createLocalAccount(
        name: 'Weak Password',
        email: 'weak@example.com',
        password: 'weakpassword',
        remember: false,
      ),
      'Password does not meet all security requirements.',
    );
    expect(
      await alice.createLocalAccount(
        name: 'Alice',
        email: 'Alice@example.com',
        password: 'AlicePass1!',
        remember: true,
      ),
      isNull,
    );
    expect(alice.count, 5);
    await alice.setBudget(8000);
    await alice.setDarkMode(true);
    await alice.addTransaction(
      'Alice private transaction',
      'Food',
      4200,
      TxType.expense,
      DateTime(2026, 1, 10),
    );
    final db = await LocalDb.open();
    final savedTransaction = await db.query(
      'transactions',
      where: 'title = ?',
      whereArgs: ['Alice private transaction'],
    );
    expect(savedTransaction.single['amount_centavos'], 4200);
    expect(savedTransaction.single.containsKey('amount'), isFalse);
    final savedBudget = await db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['account.1.budget'],
    );
    expect(savedBudget.single['value'], '800000');
    await alice.saveSpendingPlan(
      period: SpendingPeriod.daily,
      totalCentavos: 20000,
      categoryLimitsCentavos: const {'Food': 15000, 'Transport': 2000},
    );
    await alice.saveSpendingPlan(
      period: SpendingPeriod.monthly,
      totalCentavos: 800000,
      categoryLimitsCentavos: const {'Bills': 300000},
    );
    expect(alice.monthlyBudget, 8000);
    expect(
      alice.spendingPlanFor(SpendingPeriod.daily)?.categoryLimitsCentavos,
      {'Food': 15000, 'Transport': 2000},
    );
    await expectLater(
      alice.saveSpendingPlan(
        period: SpendingPeriod.daily,
        totalCentavos: 10000,
        categoryLimitsCentavos: const {'Food': 8000, 'Transport': 3000},
      ),
      throwsArgumentError,
    );
    final savedPlans = await db.query(
      'spending_plans',
      where: 'account_id = ?',
      whereArgs: [1],
    );
    expect(savedPlans, hasLength(2));
    final recurring = RecurringItem(
      title: 'Internet bill',
      category: 'Bills',
      amountCentavos: 129900,
      type: TxType.expense,
      frequency: RecurrenceFrequency.monthly,
      dueDate: DateTime(2026, 1, 15),
    );
    await alice.addRecurringItem(recurring);
    expect(alice.count, 6);
    expect(alice.recurringItems.single.title, 'Internet bill');
    final savedRecurring = await db.query(
      'recurring_items',
      where: 'id = ?',
      whereArgs: [recurring.id],
    );
    expect(savedRecurring.single['account_id'], 1);
    expect(savedRecurring.single['amount_centavos'], 129900);

    expect(
      await alice.createLocalAccount(
        name: 'Duplicate',
        email: 'alice@EXAMPLE.com',
        password: 'AnotherPass2@',
        remember: true,
      ),
      'An account with this email already exists on this device.',
    );

    await alice.signOut();
    expect(
      await alice.signIn(
        email: 'alice@example.com',
        password: 'wrong password',
        remember: true,
      ),
      'Email or password is incorrect.',
    );
    expect(alice.loggedIn, isFalse);

    expect(
      await alice.signIn(
        email: 'ALICE@example.com',
        password: 'AlicePass1!',
        remember: true,
      ),
      isNull,
    );
    expect(alice.count, 6);
    expect(alice.monthlyBudget, 8000);
    expect(
      alice.spendingPlanFor(SpendingPeriod.daily)?.totalCentavos,
      20000,
    );
    expect(alice.darkMode, isTrue);
    await alice.signOut();

    final bob = AppState();
    await bob.load();
    expect(
      await bob.createLocalAccount(
        name: 'Bob',
        email: 'bob@example.com',
        password: 'BobPass1!',
        remember: false,
      ),
      isNull,
    );
    expect(bob.count, 0);
    expect(bob.monthlyBudget, 10000);
    expect(bob.darkMode, isFalse);
    expect(bob.spendingPlans, isEmpty);
    await bob.addTransaction(
      'Bob private transaction',
      'Bills',
      9900,
      TxType.expense,
      DateTime(2026, 1, 11),
    );
    await bob.setBudget(12000);
    await bob.signOut();

    final restoredSession = AppState();
    await restoredSession.load();
    expect(restoredSession.loggedIn, isFalse);
    expect(restoredSession.email, 'bob@example.com');

    expect(
      await restoredSession.signIn(
        email: 'alice@example.com',
        password: 'AlicePass1!',
        remember: true,
      ),
      isNull,
    );
    expect(restoredSession.count, 6);
    expect(restoredSession.recurringItems.single.title, 'Internet bill');
    expect(restoredSession.monthlyBudget, 8000);
    expect(
      restoredSession
          .spendingPlanFor(SpendingPeriod.monthly)
          ?.categoryLimitsCentavos,
      {'Bills': 300000},
    );
    expect(
      restoredSession.sorted.map((transaction) => transaction.title),
      isNot(contains('Bob private transaction')),
    );

    final rememberedSession = AppState();
    await rememberedSession.load();
    expect(rememberedSession.loggedIn, isTrue);
    expect(rememberedSession.email, 'alice@example.com');
    expect(rememberedSession.count, 6);
    await rememberedSession.signOut();

    expect(
      await restoredSession.signIn(
        email: 'bob@example.com',
        password: 'BobPass1!',
        remember: false,
      ),
      isNull,
    );
    expect(restoredSession.count, 1);
    expect(restoredSession.recurringItems, isEmpty);
    expect(restoredSession.spendingPlans, isEmpty);
    expect(restoredSession.monthlyBudget, 12000);
    expect(restoredSession.sorted.single.title, 'Bob private transaction');
  });

  test('sign out clears cached data and sign in restores the account',
      () async {
    final state = AppState();
    await state.load();
    expect(
      await state.createLocalAccount(
        name: 'Core Flow',
        email: 'core@example.com',
        password: 'CoreFlowPass1!',
        remember: false,
      ),
      isNull,
    );
    await state.addTransaction(
      'Saved expense',
      'Food',
      1200,
      TxType.expense,
      DateTime(2026, 1, 10),
    );
    await state.addRecurringItem(
      RecurringItem(
        title: 'Rent',
        category: 'Bills',
        amountCentavos: 100000,
        type: TxType.expense,
        frequency: RecurrenceFrequency.monthly,
        dueDate: DateTime(2026, 1, 1),
      ),
    );
    await state.saveSpendingPlan(
      period: SpendingPeriod.daily,
      totalCentavos: 20000,
      categoryLimitsCentavos: const {'Food': 10000},
    );

    await state.signOut();
    expect(state.loggedIn, isFalse);
    expect(state.count, 0);
    expect(state.recurringItems, isEmpty);
    expect(state.spendingPlans, isEmpty);

    expect(
      await state.signIn(
        email: 'core@example.com',
        password: 'CoreFlowPass1!',
        remember: false,
      ),
      isNull,
    );
    expect(
      state.sorted.map((transaction) => transaction.title),
      contains('Saved expense'),
    );
    expect(state.recurringItems.single.title, 'Rent');
    expect(
      state.spendingPlanFor(SpendingPeriod.daily)?.totalCentavos,
      20000,
    );
  });

  test('upgrading a v1 database keeps legacy transactions for first account',
      () async {
    final legacyDb = await databaseFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE transactions(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              category TEXT NOT NULL,
              amount REAL NOT NULL,
              type INTEGER NOT NULL,
              date INTEGER NOT NULL,
              note TEXT NOT NULL DEFAULT ''
            )
          ''');
          await db.execute('''
            CREATE TABLE settings(
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
          await db.insert('settings', {'key': 'budget', 'value': '7000'});
          await db.insert('settings', {'key': 'dark', 'value': '1'});
          await db.insert('transactions', {
            'title': 'Legacy groceries',
            'category': 'Food',
            'amount': 23.5,
            'type': TxType.expense.index,
            'date': DateTime(2025, 12, 1).millisecondsSinceEpoch,
            'note': '',
          });
        },
      ),
    );
    await legacyDb.close();

    final state = AppState();
    await state.load();
    expect(state.hasUnassignedTransactions, isTrue);

    expect(
      await state.createLocalAccount(
        name: 'First User',
        email: 'first@example.com',
        password: 'FirstPass1!',
        remember: false,
      ),
      isNull,
    );
    expect(state.count, 1);
    expect(state.sorted.single.title, 'Legacy groceries');
    expect(state.monthlyBudget, 7000);
    expect(state.darkMode, isTrue);
    expect(state.hasUnassignedTransactions, isFalse);
  });

  test('amount parsing accepts positive cent precision only', () {
    expect(parseAmountCentavos('1,234.50'), 123450);
    expect(parseAmountCentavos('0.01'), 1);
    expect(parseAmountCentavos('12.345'), isNull);
    expect(parseAmountCentavos('1,23.00'), isNull);
    expect(parseAmountCentavos('0.00'), isNull);
  });

  test('weekly and monthly reminders calculate the next local occurrence', () {
    final weekly = RecurringItem(
      title: 'Rent',
      category: 'Bills',
      amountCentavos: 100000,
      type: TxType.expense,
      frequency: RecurrenceFrequency.weekly,
      dueDate: DateTime(2026, 3, 1),
    );
    expect(
      nextRecurringDate(weekly, DateTime(2026, 3, 3, 10)),
      DateTime(2026, 3, 8, 9),
    );

    final monthly = RecurringItem(
      title: 'Subscription',
      category: 'Bills',
      amountCentavos: 10000,
      type: TxType.expense,
      frequency: RecurrenceFrequency.monthly,
      dueDate: DateTime(2026, 1, 28),
    );
    expect(
      nextRecurringDate(monthly, DateTime(2026, 1, 28, 10)),
      DateTime(2026, 2, 28, 9),
    );

    monthly.dueDate = DateTime(2026, 1, 29);
    expect(monthly.validate, throwsArgumentError);
  });

  test('spending summaries respect daily, Monday-based weekly, and month edges',
      () {
    final transactions = [
      Transaction(
        title: 'Monday lunch',
        category: 'Food',
        amount: 10,
        type: TxType.expense,
        date: DateTime(2026, 3, 2, 8),
      ),
      Transaction(
        title: 'Sunday fare',
        category: 'Transport',
        amount: 2.5,
        type: TxType.expense,
        date: DateTime(2026, 3, 8, 23, 59),
      ),
      Transaction(
        title: 'Salary',
        category: 'Salary',
        amount: 1000,
        type: TxType.income,
        date: DateTime(2026, 3, 8, 12),
      ),
      Transaction(
        title: 'Next Monday coffee',
        category: 'Food',
        amount: 1,
        type: TxType.expense,
        date: DateTime(2026, 3, 9),
      ),
      Transaction(
        title: 'Month-end bill',
        category: 'Bills',
        amount: 4,
        type: TxType.expense,
        date: DateTime(2026, 3, 31, 23, 59),
      ),
      Transaction(
        title: 'Next month fare',
        category: 'Transport',
        amount: 1,
        type: TxType.expense,
        date: DateTime(2026, 4, 1),
      ),
    ];

    expect(
      spendingPeriodStart(SpendingPeriod.weekly, DateTime(2026, 3, 8)),
      DateTime(2026, 3, 2),
    );
    expect(
      totalExpensesForSpendingPeriod(
        transactions,
        SpendingPeriod.daily,
        DateTime(2026, 3, 8),
      ),
      250,
    );
    expect(
      totalExpensesForSpendingPeriod(
        transactions,
        SpendingPeriod.weekly,
        DateTime(2026, 3, 8),
      ),
      1250,
    );
    expect(
      totalExpensesForSpendingPeriod(
        transactions,
        SpendingPeriod.weekly,
        DateTime(2026, 3, 9),
      ),
      100,
    );
    expect(
      totalExpensesForSpendingPeriod(
        transactions,
        SpendingPeriod.monthly,
        DateTime(2026, 3, 8),
      ),
      1750,
    );
    expect(
      categoryExpensesForSpendingPeriod(
        transactions,
        SpendingPeriod.daily,
        DateTime(2026, 3, 8),
      ),
      {'Transport': 250},
    );
  });

  test('upgrading a v2 database rounds stored money and budget to centavos',
      () async {
    final legacyDb = await databaseFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE accounts(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              email TEXT NOT NULL COLLATE NOCASE UNIQUE,
              name TEXT NOT NULL,
              password_salt TEXT NOT NULL,
              password_hash TEXT NOT NULL,
              created_at INTEGER NOT NULL
            )
          ''');
          await db.insert('accounts', {
            'email': 'legacy@example.com',
            'name': 'Legacy User',
            'password_salt': 'salt',
            'password_hash': 'hash',
            'created_at': 1,
          });
          await db.execute('''
            CREATE TABLE transactions(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              account_id INTEGER,
              title TEXT NOT NULL,
              category TEXT NOT NULL,
              amount REAL NOT NULL,
              type INTEGER NOT NULL,
              date INTEGER NOT NULL,
              note TEXT NOT NULL DEFAULT ''
            )
          ''');
          await db.execute(
              'CREATE INDEX transactions_account_id ON transactions(account_id)');
          await db.insert('transactions', {
            'account_id': 1,
            'title': 'Legacy decimal amount',
            'category': 'Food',
            'amount': 12.345,
            'type': TxType.expense.index,
            'date': DateTime(2026, 1, 1).millisecondsSinceEpoch,
            'note': '',
          });
          await db.execute('''
            CREATE TABLE settings(
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
          await db.insert('settings', {
            'key': 'account.1.budget',
            'value': '1234.56',
          });
        },
      ),
    );
    await legacyDb.close();

    final db = await LocalDb.open();
    expect(await db.getVersion(), 5);
    expect(await db.query('spending_plans'), isEmpty);
    expect(await db.query('spending_plan_categories'), isEmpty);
    final transaction = (await db.query('transactions')).single;
    expect(transaction['account_id'], 1);
    expect(transaction['amount_centavos'], 1235);
    expect(transaction.containsKey('amount'), isFalse);
    final budget = await db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['account.1.budget'],
    );
    expect(budget.single['value'], '123456');
    expect((await db.query('accounts')).single['email'], 'legacy@example.com');
  });
}
