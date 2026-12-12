import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pennywise/main.dart';

void main() {
  testWidgets('PennyWise opens to its splash screen', (tester) async {
    await tester.pumpWidget(const PennyWiseApp());

    expect(find.text('PennyWise'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Your money, your device.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion skips the delayed entrance animation',
      (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: FadeSlideIn(
            delay: Duration(seconds: 1),
            child: Text('Accessible content'),
          ),
        ),
      ),
    );

    expect(find.text('Accessible content'), findsOneWidget);
    expect(find.byType(SlideTransition), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Accessible content'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('primary screens remain usable with larger text', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Widget scaledApp(Widget screen) => MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Scaffold(body: screen),
        );

    await tester.pumpWidget(scaledApp(const ExpensesScreen()));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(scaledApp(const ProfileScreen()));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(scaledApp(const LoginScreen()));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(scaledApp(const LoginScreen(createAccount: true)));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(scaledApp(const TransactionSheet()));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(scaledApp(const SpendingPlanScreen()));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('welcome screen routes to separate sign-in and signup forms',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: WelcomeScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your money, your device.'), findsOneWidget);
    await tester.tap(find.text("Don't have an account? Sign up"));
    await tester.pumpAndSettle();

    expect(find.text('PennyWise'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Already have an account?'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
    expect(find.textContaining('Stored only on this device'), findsOneWidget);

    await tester.tap(find.byTooltip('Back to welcome'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Name'), findsNothing);
  });

  testWidgets('signup password requirements and confirmation update live',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LoginScreen(createAccount: true)),
    );
    await tester.pumpAndSettle();

    expect(find.text('At least 8 characters'), findsNothing);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(2), 'Password');
    await tester.pump();

    expect(find.text('At least 8 characters'), findsOneWidget);
    expect(find.text('One uppercase letter'), findsOneWidget);
    expect(find.text('One lowercase letter'), findsOneWidget);
    expect(find.text('One number'), findsOneWidget);
    expect(find.text('One symbol'), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsNWidgets(2));

    await tester.enterText(fields.at(2), 'Password1!');
    await tester.pump();
    await tester.enterText(fields.at(3), 'Password1?');
    await tester.pump();
    expect(find.text('Passwords match'), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsOneWidget);

    await tester.enterText(fields.at(3), 'Password1!');
    await tester.pump();
    expect(find.byIcon(Icons.cancel), findsNothing);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(6));
  });

  testWidgets('login back button stays fixed and root login offers signup',
      (tester) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pumpAndSettle();
    final backButton = find.byTooltip('Back to welcome');
    final initialBackTop = tester.getTopLeft(backButton).dy;

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels,
      greaterThan(0),
    );
    expect(tester.getTopLeft(backButton).dy, initialBackTop);

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm password'), findsOneWidget);

    await tester.tap(backButton);
    await tester.pumpAndSettle();
    expect(find.text('Your money, your device.'), findsOneWidget);
  });

  testWidgets('recurring reminders are accessible and do not auto-log',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MaterialApp(home: RecurringScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Recurring reminders'), findsOneWidget);
    expect(
      find.textContaining('will not add a transaction until you record it'),
      findsOneWidget,
    );
    expect(find.text('Add reminder'), findsOneWidget);
  });

  testWidgets('spending plan is reachable from Profile', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Recurring bills and income'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Spending Plan'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Spending Plan'));
    await tester.pumpAndSettle();

    expect(find.text('Spending plan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('canceling personal information closes the dialog cleanly',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Personal Information'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Personal Information'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Personal Information'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('monthly totals filter by both month and transaction type', () {
    final transactions = [
      Transaction(
        title: 'March expense',
        category: 'Food',
        amount: 12.5,
        type: TxType.expense,
        date: DateTime(2026, 3, 1),
      ),
      Transaction(
        title: 'March income',
        category: 'Salary',
        amount: 900,
        type: TxType.income,
        date: DateTime(2026, 3, 31),
      ),
      Transaction(
        title: 'April expense',
        category: 'Bills',
        amount: 50,
        type: TxType.expense,
        date: DateTime(2026, 4, 1),
      ),
      Transaction(
        title: 'Last year expense',
        category: 'Shopping',
        amount: 100,
        type: TxType.expense,
        date: DateTime(2025, 3, 15),
      ),
    ];

    expect(
      totalForMonth(transactions, DateTime(2026, 3), TxType.expense),
      12.5,
    );
    expect(
      totalForMonth(transactions, DateTime(2026, 3), TxType.income),
      900,
    );
  });

  testWidgets('resetting sample data requires confirmation', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Reset Sample Data'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Reset Sample Data'));
    await tester.pumpAndSettle();

    expect(find.text('Replace all transactions?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Replace all transactions?'), findsNothing);
  });
}
