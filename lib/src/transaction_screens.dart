part of '../main.dart';

// ============================================================
// MAIN SHELL (bottom navigation)
// ============================================================
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !appState.loggedIn || !appState.notifications) return;
      final scheduled = await appState.syncRecurringReminders();
      if (!scheduled && mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Some recurring reminders could not be scheduled.'),
          ),
        );
      }
    });
  }

  void goTo(int i) {
    if (i == index) return;
    setState(() => index = i);
  }

  Widget _page() {
    switch (index) {
      case 0:
        return DashboardScreen(onNavigate: goTo);
      case 1:
        return const ExpensesScreen();
      case 2:
        return const ReportsScreen();
      default:
        return const ProfileScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final showFab = index <= 1;
    return Scaffold(
      body: AnimatedSwitcher(
        duration: motionDuration(context, const Duration(milliseconds: 180)),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(index), child: _page()),
      ),
      floatingActionButton: IgnorePointer(
        ignoring: !showFab,
        child: AnimatedScale(
          scale: showFab ? 1 : 0,
          duration: motionDuration(context, const Duration(milliseconds: 180)),
          curve: showFab ? Curves.easeOutCubic : Curves.easeIn,
          child: FloatingActionButton.extended(
            backgroundColor: kPurple,
            foregroundColor: Colors.white,
            onPressed: () => showTransactionSheet(context),
            icon: const Icon(Icons.add),
            label: const Text('Add'),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          goTo(i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Expenses',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 2. DASHBOARD SCREEN
// ============================================================
class DashboardScreen extends StatelessWidget {
  final void Function(int) onNavigate;
  const DashboardScreen({super.key, required this.onNavigate});

  static Duration _d(int i) => Duration(milliseconds: 70 * math.min(i, 9));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final s = appState;
        final recent = s.sorted.take(4).toList();
        final byCat = s.expenseByCategory.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        var i = 0;
        final blocks = <Widget>[
          // ---- Header
          FadeSlideIn(
            delay: _d(i++),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${greeting()}, ${s.firstName}!',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: mutedColor(context)),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const WavingHand(),
                        ],
                      ),
                      const Text(
                        'Dashboard',
                        style: TextStyle(
                            fontSize: 28, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                Pressable(
                  onTap: () => onNavigate(3),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: const Color(0x266C4CF1),
                    child: Text(
                      s.initial,
                      style: TextStyle(
                        color: accentColor(context),
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ---- Balance card
          FadeSlideIn(delay: _d(i++), child: _BalanceCard(state: s)),
          const SizedBox(height: 22),

          // ---- Quick actions
          FadeSlideIn(
            delay: _d(i++),
            child: Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: 8,
              runSpacing: 12,
              children: [
                _QuickAction(
                  icon: Icons.remove_circle_outline,
                  label: 'Expense',
                  color: kRed,
                  onTap: () => showTransactionSheet(context,
                      initialType: TxType.expense),
                ),
                _QuickAction(
                  icon: Icons.add_circle_outline,
                  label: 'Income',
                  color: kGreen,
                  onTap: () =>
                      showTransactionSheet(context, initialType: TxType.income),
                ),
                _QuickAction(
                  icon: Icons.history,
                  label: 'History',
                  color: accentColor(context),
                  onTap: () => onNavigate(1),
                ),
                _QuickAction(
                  icon: Icons.pie_chart_outline,
                  label: 'Reports',
                  color: kOrange,
                  onTap: () => onNavigate(2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ---- Financial overview
          FadeSlideIn(
              delay: _d(i++), child: sectionTitle('Financial Overview')),
          const SizedBox(height: 12),
          FadeSlideIn(
            delay: _d(i++),
            child: Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'Income',
                    amount: s.totalIncome,
                    icon: Icons.arrow_downward,
                    color: kGreen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    title: 'Expenses',
                    amount: s.totalExpenses,
                    icon: Icons.arrow_upward,
                    color: kRed,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---- Budget tracker
          FadeSlideIn(delay: _d(i++), child: _BudgetCard(state: s)),
          const SizedBox(height: 16),

          // ---- Top spending insight
          if (byCat.isNotEmpty) ...[
            FadeSlideIn(
              delay: _d(i++),
              child: _InsightCard(
                icon: Icons.insights,
                text: 'Your biggest spending category is ${byCat.first.key} '
                    '(${money(byCat.first.value)}, '
                    '${(byCat.first.value / s.totalExpenses * 100).toStringAsFixed(0)}% of expenses).',
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ---- Recent transactions
          const SizedBox(height: 8),
          FadeSlideIn(
            delay: _d(i++),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                sectionTitle('Recent Transactions'),
                TextButton(
                  onPressed: () => onNavigate(1),
                  child: const Text('See All'),
                ),
              ],
            ),
          ),
          if (recent.isEmpty)
            const _EmptyState(
              icon: Icons.receipt_long,
              message: 'Nothing here yet.\nTap "Add" and log your first one!',
            ),
          for (final t in recent)
            FadeSlideIn(
              // keyed by id so a brand-new transaction animates in
              // but the old ones don't replay
              key: ValueKey('recent-${t.id}'),
              delay: _d(i++),
              from: const Offset(0.08, 0),
              child: TransactionTile(
                tx: t,
                onTap: () => showTransactionSheet(context, existing: t),
              ),
            ),
        ];

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: blocks,
          ),
        );
      },
    );
  }
}

/// Budget card with two animated background accents.
class _BalanceCard extends StatefulWidget {
  final AppState state;
  const _BalanceCard({required this.state});

  @override
  State<_BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<_BalanceCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 7));
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = reduceMotion(context);
    if (_reduceMotion) {
      _c.stop();
      _c.value = 0.5;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _bubble(double size, int alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withAlpha(alpha),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _reduceMotion ? 0.5 : Curves.easeInOut.transform(_c.value);
        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [kPurple, kDeepPurple],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: kPurple.withAlpha(70),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -40 + 30 * t,
                top: -50 + 20 * t,
                child: _bubble(150, 24),
              ),
              Positioned(
                left: -30 + 20 * (1 - t),
                bottom: -60 + 25 * t,
                child: _bubble(120, 18),
              ),
              child!,
            ],
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(23),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('AVAILABLE BALANCE',
                style: TextStyle(color: Colors.white)),
            const SizedBox(height: 10),
            CountUp(
              value: s.balance,
              format: money,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 6,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.savings, color: Colors.white, size: 18),
                    SizedBox(width: 6),
                    Text('Personal Savings',
                        style: TextStyle(color: Colors.white)),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: CountUp(
                    value: s.savingsRate,
                    format: (v) => 'Saved ${v.toStringAsFixed(0)}%',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = color == kPurple ? accentColor(context) : color;
    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          children: [
            CircleAvatar(
              radius: 27,
              backgroundColor: iconColor.withAlpha(35),
              child: Icon(icon, color: iconColor, size: 28),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final double amount;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withAlpha(35),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 10),
          Text(title, style: TextStyle(color: mutedColor(context))),
          const SizedBox(height: 4),
          FittedBox(
            child: CountUp(
              value: amount,
              format: money,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final AppState state;
  const _BudgetCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final monthlyExpenses = state.currentMonthExpenses;
    final ratio = state.budgetUsed;
    final color = ratio >= 1 ? kRed : (ratio >= 0.75 ? kOrange : kGreen);
    final String message;
    if (ratio >= 1) {
      message =
          'Over budget by ${money(monthlyExpenses - state.monthlyBudget)}.';
    } else if (ratio >= 0.75) {
      message =
          'Careful! You have used ${(ratio * 100).toStringAsFixed(0)}% of your budget.';
    } else {
      message =
          'On track. ${money(state.monthlyBudget - monthlyExpenses)} left to spend.';
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text('Monthly Budget',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text(
                '${money(monthlyExpenses)} / ${money(state.monthlyBudget)}',
                style: TextStyle(color: mutedColor(context), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<Color?>(
            tween: ColorTween(begin: color, end: color),
            duration:
                motionDuration(context, const Duration(milliseconds: 250)),
            builder: (context, animated, _) {
              final c = animated ?? color;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                        begin: 0, end: ratio.clamp(0.0, 1.0).toDouble()),
                    duration: motionDuration(
                        context, const Duration(milliseconds: 350)),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => LinearProgressIndicator(
                      value: v,
                      minHeight: 10,
                      color: c,
                      backgroundColor: c.withAlpha(35),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Pulse(
                        active: ratio >= 1,
                        child: Icon(
                          ratio >= 1
                              ? Icons.warning_amber
                              : Icons.check_circle_outline,
                          color: c,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: motionDuration(
                              context, const Duration(milliseconds: 150)),
                          layoutBuilder: leftLayout,
                          child: Text(
                            message,
                            key: ValueKey(message),
                            style: TextStyle(color: c, fontSize: 13),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InsightCard({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x1F6C4CF1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: accentColor(context)),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedSwitcher(
              duration:
                  motionDuration(context, const Duration(milliseconds: 150)),
              layoutBuilder: leftLayout,
              child: Text(
                text,
                key: ValueKey(text),
                style: TextStyle(
                    color: accentColor(context),
                    fontWeight: FontWeight.w600,
                    fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        children: [
          Bobbing(child: Icon(icon, size: 56, color: mutedColor(context))),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: mutedColor(context)),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TRANSACTION TILE (reusable)
// ============================================================
class TransactionTile extends StatelessWidget {
  final Transaction tx;
  final VoidCallback? onTap;
  const TransactionTile({super.key, required this.tx, this.onTap});

  @override
  Widget build(BuildContext context) {
    final info = categoryOf(tx.category);
    final isExpense = tx.type == TxType.expense;
    return Card(
      color: cardColor(context),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: info.color.withAlpha(35),
          child: Icon(info.icon, color: info.color),
        ),
        title: Text(
          tx.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          tx.note.isEmpty ? tx.category : '${tx.category} • ${tx.note}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          '${isExpense ? '-' : '+'}${money(tx.amount)}',
          style: TextStyle(
            color: isExpense ? kRed : kGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

// shared by every "deleted – UNDO" snackbar
void showDeletedSnack(ScaffoldMessengerState messenger, Transaction t) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('"${t.title}" deleted'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () async {
            await saveWithStorageFeedback(
              messenger.context,
              () => appState.restore(t),
            );
          },
        ),
      ),
    );
}

// ============================================================
// 3. EXPENSES SCREEN (search, filter, swipe to delete, edit)
// ============================================================
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String query = '';
  String category = 'All';
  String typeFilter = 'All';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final s = appState;
        final q = query.trim().toLowerCase();

        final list = s.sorted.where((t) {
          if (typeFilter == 'Expenses' && t.type != TxType.expense) {
            return false;
          }
          if (typeFilter == 'Income' && t.type != TxType.income) return false;
          if (category != 'All' && t.category != category) return false;
          if (q.isNotEmpty &&
              !t.title.toLowerCase().contains(q) &&
              !t.category.toLowerCase().contains(q) &&
              !t.note.toLowerCase().contains(q)) {
            return false;
          }
          return true;
        }).toList();

        // Build list with date headers
        final items = <Widget>[];
        String? lastLabel;
        var n = 0;
        for (final t in list) {
          final label = dateLabel(t.date);
          if (label != lastLabel) {
            items.add(Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: Text(
                label,
                style: TextStyle(
                  color: mutedColor(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ));
            lastLabel = label;
          }
          items.add(
            FadeSlideIn(
              key: ValueKey('tx-${t.id}'),
              delay: Duration(milliseconds: 45 * math.min(n++, 8)),
              from: const Offset(0.08, 0),
              child: Dismissible(
                key: ValueKey(t.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.only(right: 24),
                  alignment: Alignment.centerRight,
                  decoration: BoxDecoration(
                    color: kRed,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) async {
                  HapticFeedback.mediumImpact();
                  final messenger = ScaffoldMessenger.of(context);
                  final deleted = await saveWithStorageFeedback(
                    context,
                    () => appState.remove(t),
                  );
                  if (deleted) {
                    showDeletedSnack(messenger, t);
                  } else if (mounted) {
                    setState(() {});
                  }
                },
                child: TransactionTile(
                  tx: t,
                  onTap: () => showTransactionSheet(context, existing: t),
                ),
              ),
            ),
          );
        }

        final filterNames = [
          'All',
          ...expenseCategories.map((c) => c.name),
          ...incomeCategories.map((c) => c.name),
        ];

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              FadeSlideIn(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('My Expenses',
                        style: TextStyle(
                            fontSize: 27, fontWeight: FontWeight.bold)),
                    Text('Manage your daily spending.',
                        style: TextStyle(color: mutedColor(context))),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // ---- Total card
              FadeSlideIn(
                delay: const Duration(milliseconds: 80),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: kPurple,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: kPurple.withAlpha(60),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Expenses',
                              style: TextStyle(color: Colors.white)),
                          const SizedBox(height: 8),
                          CountUp(
                            value: s.totalExpenses,
                            format: money,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 27,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Transactions',
                              style: TextStyle(color: Colors.white)),
                          const SizedBox(height: 8),
                          CountUp(
                            value: s.count.toDouble(),
                            format: (v) => v.round().toString(),
                            duration: const Duration(milliseconds: 450),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // ---- Search
              FadeSlideIn(
                delay: const Duration(milliseconds: 150),
                child: TextField(
                  onChanged: (v) => setState(() => query = v),
                  decoration: InputDecoration(
                    hintText: 'Search transactions...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: cardColor(context),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ---- Type filter
              FadeSlideIn(
                delay: const Duration(milliseconds: 200),
                child: MediaQuery.textScalerOf(context).scale(1) >= 1.5
                    ? Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: ['All', 'Expenses', 'Income']
                            .map(
                              (name) => ChoiceChip(
                                label: Text(name),
                                selected: typeFilter == name,
                                onSelected: (_) =>
                                    setState(() => typeFilter = name),
                              ),
                            )
                            .toList(),
                      )
                    : SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'All', label: Text('All')),
                            ButtonSegment(
                                value: 'Expenses', label: Text('Expenses')),
                            ButtonSegment(
                                value: 'Income', label: Text('Income')),
                          ],
                          selected: {typeFilter},
                          onSelectionChanged: (set) =>
                              setState(() => typeFilter = set.first),
                        ),
                      ),
              ),
              const SizedBox(height: 12),

              // ---- Category chips
              FadeSlideIn(
                delay: const Duration(milliseconds: 250),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final name in filterNames)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(name),
                            selected: category == name,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => category = name);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              sectionTitle('All Transactions'),
              Text(
                'Swipe left to delete • Tap to edit',
                style: TextStyle(color: mutedColor(context), fontSize: 12),
              ),
              // AnimatedSize makes the empty message grow in smoothly
              // instead of popping up when a filter matches nothing
              AnimatedSize(
                duration:
                    motionDuration(context, const Duration(milliseconds: 180)),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: list.isEmpty
                    ? const _EmptyState(
                        icon: Icons.search_off,
                        message: 'Nothing matches that search or filter.',
                      )
                    : const SizedBox(width: double.infinity),
              ),
              ...items,
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// ADD / EDIT TRANSACTION SHEET
// ============================================================
void showTransactionSheet(
  BuildContext context, {
  Transaction? existing,
  TxType? initialType,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        TransactionSheet(existing: existing, initialType: initialType),
  );
}

class TransactionSheet extends StatefulWidget {
  final Transaction? existing;
  final TxType? initialType;
  const TransactionSheet({super.key, this.existing, this.initialType});

  @override
  State<TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends State<TransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late TxType _type;
  late String _category;
  late DateTime _date;
  bool _saving = false;

  bool get isEditing => widget.existing != null;

  List<CategoryInfo> get _categories =>
      _type == TxType.expense ? expenseCategories : incomeCategories;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.initialType ?? TxType.expense;
    _title = TextEditingController(text: e?.title ?? '');
    _amount = TextEditingController(
        text: e == null ? '' : e.amount.toStringAsFixed(2));
    _note = TextEditingController(text: e?.note ?? '');
    _category = e?.category ?? _categories.first.name;
    final now = DateTime.now();
    _date = e?.date ?? DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final amountCentavos = parseAmountCentavos(_amount.text)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() => _saving = true);
    final saved = await saveWithStorageFeedback(context, () async {
      if (isEditing) {
        final existing = widget.existing!;
        await appState.updateTransaction(Transaction(
          id: existing.id,
          title: _title.text.trim(),
          amount: amountCentavos / _centavosPerPeso,
          category: _category,
          type: _type,
          date: _date,
          note: _note.text.trim(),
        ));
      } else {
        await appState.addTransaction(
          _title.text.trim(),
          _category,
          amountCentavos,
          _type,
          _date,
          note: _note.text.trim(),
        );
      }
    });
    if (!saved) {
      if (mounted) setState(() => _saving = false);
      return;
    }
    if (!mounted) return;

    HapticFeedback.lightImpact();
    navigator.pop();
    final now = DateTime.now();
    final isCurrentMonth = _date.year == now.year && _date.month == now.month;
    final over = isCurrentMonth &&
        _type == TxType.expense &&
        appState.currentMonthExpenses > appState.monthlyBudget;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            over
                ? 'Saved, but you are over your monthly budget!'
                : (isEditing ? 'Transaction updated.' : 'Transaction saved.'),
          ),
        ),
      );
  }

  Widget _step(int i, Widget child) => FadeSlideIn(
        delay: Duration(milliseconds: 40 * i),
        duration: const Duration(milliseconds: 180),
        from: const Offset(0, 0.03),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  isEditing ? 'Edit Transaction' : 'Add New Transaction',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),
              _step(
                0,
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<TxType>(
                    segments: const [
                      ButtonSegment(
                        value: TxType.expense,
                        label: Text('Expense'),
                        icon: Icon(Icons.arrow_upward),
                      ),
                      ButtonSegment(
                        value: TxType.income,
                        label: Text('Income'),
                        icon: Icon(Icons.arrow_downward),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (set) {
                      setState(() {
                        _type = set.first;
                        _category = _categories.first.name;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _step(
                1,
                TextFormField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    prefixIcon: Icon(Icons.edit),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Please enter a name.' : null,
                ),
              ),
              const SizedBox(height: 14),
              _step(
                2,
                TextFormField(
                  controller: _amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount (₱)',
                    prefixIcon: Icon(Icons.payments_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (parseAmountCentavos(v ?? '') == null) {
                      return 'Enter a positive amount with up to 2 decimals.';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 16),
              const Text('Category',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration:
                    motionDuration(context, const Duration(milliseconds: 150)),
                layoutBuilder: leftLayout,
                child: Wrap(
                  key: ValueKey(_type),
                  spacing: 8,
                  runSpacing: 4,
                  children: _categories.map((c) {
                    return ChoiceChip(
                      avatar: Icon(c.icon, size: 18, color: c.color),
                      label: Text(c.name),
                      selected: _category == c.name,
                      selectedColor: c.color.withAlpha(50),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _category = c.name);
                      },
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              _step(
                3,
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text('Date: ${dateLabel(_date)}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _step(
                4,
                TextFormField(
                  controller: _note,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    prefixIcon: Icon(Icons.notes),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _step(
                5,
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kPurple),
                    onPressed: _saving ? null : _save,
                    child: Text(
                      _saving ? 'SAVING...' : (isEditing ? 'UPDATE' : 'SAVE'),
                    ),
                  ),
                ),
              ),
              if (isEditing) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: kRed),
                    onPressed: () async {
                      final t = widget.existing!;
                      final messenger = ScaffoldMessenger.of(context);
                      final deleted = await saveWithStorageFeedback(
                        context,
                        () => appState.remove(t),
                      );
                      if (!deleted || !context.mounted) return;
                      Navigator.pop(context);
                      showDeletedSnack(messenger, t);
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete transaction'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
