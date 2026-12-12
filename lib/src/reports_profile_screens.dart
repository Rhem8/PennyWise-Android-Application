part of '../main.dart';

// ============================================================
// 4. REPORTS SCREEN
// ============================================================
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static Duration _d(int i) => Duration(milliseconds: 80 * i);

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _selectedMonth.year == now.year && _selectedMonth.month == now.month;
  }

  void _changeMonth(int offset) {
    final next = DateTime(_selectedMonth.year, _selectedMonth.month + offset);
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    if (next.isAfter(currentMonth)) return;
    setState(() => _selectedMonth = next);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final s = appState;
        final transactions = s.transactionsForMonth(_selectedMonth);
        final total = s.expensesForMonth(_selectedMonth);
        final income = s.incomeForMonth(_selectedMonth);
        final savingsRate = income <= 0
            ? 0.0
            : ((income - total) / income * 100).clamp(0.0, 100.0).toDouble();
        final entries = s
            .expenseByCategoryForMonth(_selectedMonth)
            .entries
            .toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final counts = s.expenseCountByCategoryForMonth(_selectedMonth);
        final expenseList =
            transactions.where((t) => t.type == TxType.expense).toList();

        Transaction? biggest;
        for (final t in expenseList) {
          if (biggest == null || t.amount > biggest.amount) biggest = t;
        }
        final average = expenseList.isEmpty ? 0.0 : total / expenseList.length;

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
            children: [
              FadeSlideIn(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Spending Reports',
                        style: TextStyle(
                            fontSize: 27, fontWeight: FontWeight.bold)),
                    Text('Check where your money goes.',
                        style: TextStyle(color: mutedColor(context))),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FadeSlideIn(
                delay: _d(1),
                child: Container(
                  decoration: BoxDecoration(
                    color: cardColor(context),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Previous month',
                        onPressed: () => _changeMonth(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            monthLabel(_selectedMonth),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next month',
                        onPressed:
                            _isCurrentMonth ? null : () => _changeMonth(1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ---- Total + donut
              FadeSlideIn(
                delay: _d(2),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cardColor(context),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total Spending',
                          style: TextStyle(color: mutedColor(context))),
                      const SizedBox(height: 8),
                      CountUp(
                        value: total,
                        format: money,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: accentColor(context),
                        ),
                      ),
                      if (entries.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Center(
                            child:
                                _SpendingDonut(entries: entries, total: total)),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 14,
                          runSpacing: 8,
                          children: entries.map((e) {
                            final c = categoryOf(e.key).color;
                            final pct = (e.value / total * 100).round();
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                      color: c, shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 6),
                                Text('${e.key} $pct%',
                                    style: const TextStyle(fontSize: 12)),
                              ],
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ---- Quick stats
              FadeSlideIn(
                delay: _d(3),
                child: Row(
                  children: [
                    Expanded(
                      child: _StatBox(
                        label: 'Savings Rate',
                        value: savingsRate,
                        format: (v) => '${v.toStringAsFixed(0)}%',
                        icon: Icons.savings,
                        color: kGreen,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatBox(
                        label: 'Avg. Expense',
                        value: average,
                        format: money,
                        icon: Icons.calculate,
                        color: kOrange,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (biggest != null)
                FadeSlideIn(
                  delay: _d(4),
                  child: _InsightCard(
                    icon: Icons.trending_up,
                    text:
                        'Biggest expense: ${biggest.title} (${money(biggest.amount)}) '
                        'in ${biggest.category}.',
                  ),
                ),
              const SizedBox(height: 22),
              FadeSlideIn(
                  delay: _d(5), child: sectionTitle('Expenses by Category')),
              const SizedBox(height: 14),
              if (entries.isEmpty)
                const _EmptyState(
                  icon: Icons.pie_chart_outline,
                  message: 'No expenses recorded yet.',
                ),
              for (var i = 0; i < entries.length; i++)
                FadeSlideIn(
                  key: ValueKey('cat-${entries[i].key}'),
                  delay: _d(6 + i),
                  child: _CategoryCard(
                    name: entries[i].key,
                    amount: entries[i].value,
                    pct: total == 0 ? 0.0 : entries[i].value / total,
                    count: counts[entries[i].key] ?? 0,
                  ),
                ),
              const SizedBox(height: 6),
              FadeSlideIn(
                delay: _d(7 + entries.length),
                child: const _InsightCard(
                  icon: Icons.lightbulb_outline,
                  text:
                      'Tip: logging expenses the same day makes it way easier to stick to your budget!',
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SpendingDonut extends StatelessWidget {
  final List<MapEntry<String, double>> entries;
  final double total;
  const _SpendingDonut({required this.entries, required this.total});

  @override
  Widget build(BuildContext context) {
    final fractions =
        entries.map((e) => total == 0 ? 0.0 : e.value / total).toList();
    final colors = entries.map((e) => categoryOf(e.key).color).toList();
    final track = mutedColor(context).withAlpha(30);

    return SizedBox(
      width: 190,
      height: 190,
      child: TweenAnimationBuilder<double>(
        // new key whenever the data changes -> the ring sweeps open again
        key: ValueKey('${entries.length}-${total.toStringAsFixed(2)}'),
        tween: Tween<double>(begin: 0, end: 1),
        duration: motionDuration(context, const Duration(milliseconds: 450)),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          return CustomPaint(
            painter: DonutPainter(
              fractions: fractions,
              colors: colors,
              progress: t,
              track: track,
            ),
            child: Center(
              child: Opacity(
                opacity: t.clamp(0.0, 1.0).toDouble(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${entries.length}',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: accentColor(context),
                      ),
                    ),
                    Text(entries.length == 1 ? 'category' : 'categories',
                        style: TextStyle(
                            color: mutedColor(context), fontSize: 12)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String name;
  final double amount;
  final double pct;
  final int count;

  const _CategoryCard({
    required this.name,
    required this.amount,
    required this.pct,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final info = categoryOf(name);
    return Card(
      color: cardColor(context),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: info.color.withAlpha(35),
                  child: Icon(info.icon, color: info.color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        '$count transaction${count == 1 ? '' : 's'}',
                        style:
                            TextStyle(color: mutedColor(context), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                CountUp(
                  value: amount,
                  format: money,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: pct),
              duration:
                  motionDuration(context, const Duration(milliseconds: 350)),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                color: info.color,
                backgroundColor: info.color.withAlpha(30),
                minHeight: 9,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${(pct * 100).toStringAsFixed(1)}% of total spending',
              style: TextStyle(color: mutedColor(context), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final double value;
  final String Function(double) format;
  final IconData icon;
  final Color color;

  const _StatBox({
    required this.label,
    required this.value,
    required this.format,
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
          Icon(icon, color: color),
          const SizedBox(height: 8),
          Text(label,
              style: TextStyle(color: mutedColor(context), fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(
            child: CountUp(
              value: value,
              format: format,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class SpendingPlanScreen extends StatefulWidget {
  const SpendingPlanScreen({super.key});

  @override
  State<SpendingPlanScreen> createState() => _SpendingPlanScreenState();
}

class _SpendingPlanScreenState extends State<SpendingPlanScreen> {
  final _formKey = GlobalKey<FormState>();
  SpendingPeriod _period = SpendingPeriod.monthly;
  late final TextEditingController _totalController;
  late final Map<String, TextEditingController> _categoryControllers;

  @override
  void initState() {
    super.initState();
    _totalController = TextEditingController();
    _categoryControllers = {
      for (final category in expenseCategories)
        category.name: TextEditingController(),
    };
    _loadSelectedPlan();
  }

  SpendingPlan? get _plan {
    final saved = appState.spendingPlanFor(_period);
    if (saved != null) return saved;
    if (_period == SpendingPeriod.monthly) {
      return SpendingPlan(
        period: _period,
        totalCentavos: _amountToCentavos(appState.monthlyBudget),
        categoryLimitsCentavos: const {},
      );
    }
    return null;
  }

  String get _periodRangeLabel {
    final now = DateTime.now();
    switch (_period) {
      case SpendingPeriod.daily:
        return dateLabel(now);
      case SpendingPeriod.weekly:
        final start = spendingPeriodStart(_period, now);
        final end =
            spendingPeriodEnd(_period, now).subtract(const Duration(days: 1));
        return '${dateLabel(start)} – ${dateLabel(end)}';
      case SpendingPeriod.monthly:
        return monthLabel(now);
    }
  }

  void _loadSelectedPlan() {
    final saved = appState.spendingPlanFor(_period);
    final total = saved?.totalCentavos ??
        (_period == SpendingPeriod.monthly
            ? _amountToCentavos(appState.monthlyBudget)
            : null);
    _totalController.text =
        total == null ? '' : (total / _centavosPerPeso).toStringAsFixed(2);
    for (final category in expenseCategories) {
      final limit = saved?.categoryLimitsCentavos[category.name];
      _categoryControllers[category.name]!.text =
          limit == null ? '' : (limit / _centavosPerPeso).toStringAsFixed(2);
    }
  }

  void _selectPeriod(SpendingPeriod period) {
    if (_period == period) return;
    setState(() {
      _formKey.currentState?.reset();
      _period = period;
      _loadSelectedPlan();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final totalCentavos = parseAmountCentavos(_totalController.text)!;
    final categoryLimitsCentavos = <String, int>{
      for (final entry in _categoryControllers.entries)
        if (entry.value.text.trim().isNotEmpty)
          entry.key: parseAmountCentavos(entry.value.text)!,
    };
    final allocated = categoryLimitsCentavos.values.fold<int>(
      0,
      (total, amount) => total + amount,
    );
    if (allocated > totalCentavos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Category limits cannot exceed the total limit.'),
        ),
      );
      return;
    }

    final saved = await saveWithStorageFeedback(
      context,
      () => appState.saveSpendingPlan(
        period: _period,
        totalCentavos: totalCentavos,
        categoryLimitsCentavos: categoryLimitsCentavos,
      ),
    );
    if (saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Spending plan saved.')),
      );
    }
  }

  Future<void> _remove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove this spending plan?'),
        content: const Text(
          'This removes this period’s total and category limits. '
          'Your existing monthly budget is kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final removed = await saveWithStorageFeedback(
      context,
      () => appState.removeSpendingPlan(_period),
    );
    if (!removed || !mounted) return;
    setState(_loadSelectedPlan);
  }

  @override
  void dispose() {
    _totalController.dispose();
    for (final controller in _categoryControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _periodSummary(BuildContext context, SpendingPlan plan) {
    final spent = appState.expensesForPeriodCentavos(_period, DateTime.now());
    final categorySpent =
        appState.categoryExpensesForPeriodCentavos(_period, DateTime.now());
    final ratio = (spent / plan.totalCentavos).clamp(0.0, 1.0).toDouble();
    final remaining = plan.totalCentavos - spent;
    final statusColor = remaining < 0 ? kRed : accentColor(context);
    final allocated = plan.categoryLimitsCentavos.values.fold<int>(
      0,
      (total, amount) => total + amount,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_periodRangeLabel,
                    style: TextStyle(color: mutedColor(context))),
                const SizedBox(height: 8),
                Text(
                  '${money(spent / _centavosPerPeso)} spent of '
                  '${money(plan.totalCentavos / _centavosPerPeso)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  color: statusColor,
                  backgroundColor: statusColor.withAlpha(35),
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: 8),
                Text(
                  remaining < 0
                      ? 'Over the limit by '
                          '${money(-remaining / _centavosPerPeso)}'
                      : '${money(remaining / _centavosPerPeso)} remaining',
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (allocated < plan.totalCentavos) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${money((plan.totalCentavos - allocated) / _centavosPerPeso)} '
                    'not assigned to a category',
                    style: TextStyle(color: mutedColor(context)),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (plan.categoryLimitsCentavos.isNotEmpty) ...[
          const SizedBox(height: 8),
          sectionTitle('Category limits'),
          const SizedBox(height: 8),
          for (final entry in plan.categoryLimitsCentavos.entries)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(entry.key,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          '${money((categorySpent[entry.key] ?? 0) / _centavosPerPeso)} '
                          '/ ${money(entry.value / _centavosPerPeso)}',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: ((categorySpent[entry.key] ?? 0) / entry.value)
                          .clamp(0.0, 1.0)
                          .toDouble(),
                      color: categoryOf(entry.key).color,
                      backgroundColor:
                          categoryOf(entry.key).color.withAlpha(35),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ),
              ),
            ),
        ],
        const SizedBox(height: 8),
        Text(
          'Log expenses as usual. This plan tracks your spending; it does not '
          'block purchases or create transactions.',
          style: TextStyle(color: mutedColor(context)),
        ),
      ],
    );
  }

  Widget _amountField({
    required String label,
    required TextEditingController controller,
    bool required = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        prefixText: '₱ ',
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        final text = (value ?? '').trim();
        if (text.isEmpty && !required) return null;
        if (parseAmountCentavos(text) == null) {
          return 'Enter a positive amount with up to 2 decimals.';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Spending plan')),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final plan = _plan;
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Text(
                  'Choose a period and set a total limit, then split it '
                  'across the categories that matter to you.',
                  style: TextStyle(color: mutedColor(context)),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final period in SpendingPeriod.values)
                      ChoiceChip(
                        label: Text(switch (period) {
                          SpendingPeriod.daily => 'Daily',
                          SpendingPeriod.weekly => 'Weekly',
                          SpendingPeriod.monthly => 'Monthly',
                        }),
                        selected: _period == period,
                        onSelected: (_) => _selectPeriod(period),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (plan == null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        'No ${_period.name} spending plan yet. '
                        'Set a limit below to start tracking it.',
                      ),
                    ),
                  )
                else
                  _periodSummary(context, plan),
                const SizedBox(height: 24),
                sectionTitle('Set your ${_period.name} limits'),
                const SizedBox(height: 12),
                _amountField(
                  label: 'Total spending limit',
                  controller: _totalController,
                  required: true,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Optional category limits',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                for (final category in expenseCategories) ...[
                  _amountField(
                    label: category.name,
                    controller: _categoryControllers[category.name]!,
                  ),
                  const SizedBox(height: 12),
                ],
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _save,
                    child: const Text('Save spending plan'),
                  ),
                ),
                if (appState.spendingPlanFor(_period) != null) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _remove,
                    child: const Text('Remove this plan'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// 5. PROFILE / SETTINGS SCREEN
// ============================================================
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static Duration _d(int i) => Duration(milliseconds: 70 * i);

  Future<void> _editName(BuildContext context) async {
    var editedName = appState.userName;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Personal Information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              initialValue: editedName,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              onChanged: (value) => editedName = value,
              decoration: const InputDecoration(
                labelText: 'Your name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Text('Email: ${appState.email}',
                style: TextStyle(color: mutedColor(ctx))),
            const SizedBox(height: 2),
            Text('Account: Personal', style: TextStyle(color: mutedColor(ctx))),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final v = editedName.trim();
              if (v.isEmpty) return;
              Navigator.pop(ctx, v);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && context.mounted) {
      await saveWithStorageFeedback(context, () => appState.setName(result));
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.logout, color: kRed),
        title: const Text('Log out?'),
        content: const Text('You will return to the welcome screen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final remindersCancelled = await reminderService.cancelAll();
      if (!remindersCancelled && appState.notifications && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Some reminders may still appear after you log out.'),
          ),
        );
      }
      if (!context.mounted) return;
      final signedOut = await saveWithStorageFeedback(
        context,
        appState.signOut,
      );
      if (!signedOut || !context.mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        fadeRoute(const WelcomeScreen()),
        (route) => false,
      );
    }
  }

  void _info(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final s = appState;
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
            children: [
              const FadeSlideIn(
                child: Text('My Profile',
                    style:
                        TextStyle(fontSize: 27, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 20),

              // ---- User card
              FadeSlideIn(
                delay: _d(1),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: cardColor(context),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: 1),
                        duration: motionDuration(
                          context,
                          const Duration(milliseconds: 250),
                        ),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, child) =>
                            Transform.scale(scale: v, child: child),
                        child: Pressable(
                          onTap: () => _editName(context),
                          scale: 0.97,
                          child: CircleAvatar(
                            radius: 48,
                            backgroundColor: const Color(0x266C4CF1),
                            child: Text(
                              s.initial,
                              style: TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.bold,
                                color: accentColor(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(s.userName,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold)),
                      Text(s.email,
                          style: TextStyle(color: mutedColor(context))),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0x1F6C4CF1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Personal Account',
                          style: TextStyle(
                            color: accentColor(context),
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        alignment: WrapAlignment.spaceEvenly,
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          _ProfileStat(
                            label: 'Transactions',
                            value: s.count.toDouble(),
                            format: (v) => v.round().toString(),
                          ),
                          _ProfileStat(
                            label: 'Savings',
                            value: s.savingsRate,
                            format: (v) => '${v.toStringAsFixed(0)}%',
                          ),
                          _ProfileStat(
                            label: 'Budget used',
                            value: s.budgetUsed * 100,
                            format: (v) => '${v.toStringAsFixed(0)}%',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              FadeSlideIn(delay: _d(2), child: sectionTitle('Preferences')),
              const SizedBox(height: 10),
              FadeSlideIn(
                delay: _d(3),
                child: Card(
                  color: cardColor(context),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: AnimatedSwitcher(
                          duration: motionDuration(
                            context,
                            const Duration(milliseconds: 150),
                          ),
                          transitionBuilder: (c, a) =>
                              FadeTransition(opacity: a, child: c),
                          child: Icon(
                            s.darkMode
                                ? Icons.dark_mode
                                : Icons.light_mode_outlined,
                            key: ValueKey(s.darkMode),
                            color: accentColor(context),
                          ),
                        ),
                        title: const Text('Dark Mode'),
                        value: s.darkMode,
                        onChanged: (value) => saveWithStorageFeedback(
                          context,
                          () => appState.setDarkMode(value),
                        ),
                      ),
                      SwitchListTile(
                        secondary: Icon(Icons.notifications_outlined,
                            color: accentColor(context)),
                        title: const Text('Notifications'),
                        subtitle: const Text(
                            'Reminders for recurring bills and income'),
                        value: s.notifications,
                        onChanged: (value) =>
                            changeNotificationsWithFeedback(context, value),
                      ),
                      ListTile(
                        leading: Icon(Icons.savings_outlined,
                            color: accentColor(context)),
                        title: const Text('Spending Plan'),
                        subtitle: Text(
                          'Daily, weekly and monthly limits • '
                          'Monthly: ${money(s.monthlyBudget)}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SpendingPlanScreen(),
                          ),
                        ),
                      ),
                      ListTile(
                        leading: Icon(Icons.event_repeat,
                            color: accentColor(context)),
                        title: const Text('Recurring bills and income'),
                        subtitle: const Text('Manage repeating reminders'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RecurringScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              FadeSlideIn(
                  delay: _d(4), child: sectionTitle('Account Settings')),
              const SizedBox(height: 10),
              FadeSlideIn(
                delay: _d(5),
                child: _SettingsTile(
                  icon: Icons.person_outline,
                  title: 'Personal Information',
                  onTap: () => _editName(context),
                ),
              ),
              FadeSlideIn(
                delay: _d(6),
                child: _SettingsTile(
                  icon: Icons.lock_outline,
                  title: 'Privacy and Security',
                  onTap: () => _info(
                    context,
                    'Privacy and Security',
                    'Your transactions and settings are saved in a SQLite '
                        'database on this device. Nothing is sent anywhere.',
                  ),
                ),
              ),
              FadeSlideIn(
                delay: _d(7),
                child: _SettingsTile(
                  icon: Icons.restart_alt,
                  title: 'Reset Sample Data',
                  onTap: () async {
                    final shouldReset = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        icon: const Icon(Icons.warning_amber_rounded,
                            color: kRed),
                        title: const Text('Replace all transactions?'),
                        content: const Text(
                          'This will delete every saved transaction and '
                          'restore the sample entries. This cannot be undone.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            style:
                                FilledButton.styleFrom(backgroundColor: kRed),
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: const Text('Replace data'),
                          ),
                        ],
                      ),
                    );
                    if (shouldReset != true || !context.mounted) return;
                    final messenger = ScaffoldMessenger.of(context);
                    final reset = await saveWithStorageFeedback(
                      context,
                      appState.resetSample,
                    );
                    if (!reset || !context.mounted) return;
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Sample data restored.')),
                    );
                  },
                ),
              ),
              FadeSlideIn(
                delay: _d(8),
                child: _SettingsTile(
                  icon: Icons.help_outline,
                  title: 'Help and Support',
                  onTap: () => _info(
                    context,
                    'Help and Support',
                    '• Tap "Add" to record an expense or income.\n'
                        '• Swipe a transaction left to delete it.\n'
                        '• Tap a transaction to edit it.\n'
                        '• Tap your avatar to change your name.\n'
                        '• Set spending limits in Spending Plan from Profile.\n'
                        '• Manage bill and income reminders in Profile.',
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FadeSlideIn(
                delay: _d(9),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kRed,
                    side: const BorderSide(color: kRed),
                  ),
                  onPressed: () => _confirmLogout(context),
                  icon: const Icon(Icons.logout),
                  label: const Text('LOG OUT'),
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Text('PennyWise Version 1.2.0',
                    style: TextStyle(color: mutedColor(context))),
              ),
            ],
          ),
        );
      },
    );
  }
}

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  Future<void> _editItem(
    BuildContext context, {
    RecurringItem? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => RecurringItemSheet(existing: existing),
    );
  }

  Future<void> _deleteItem(
    BuildContext context,
    RecurringItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete reminder?'),
        content: Text('Remove the recurring reminder for "${item.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final removed = await saveWithStorageFeedback(
      context,
      () => appState.removeRecurringItem(item),
    );
    if (!removed || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (appState.notifications) {
      final synced = await appState.syncRecurringReminders();
      if (!synced && context.mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Deleted, but reminders could not be refreshed.'),
          ),
        );
        return;
      }
    }
    if (context.mounted) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Recurring reminder deleted.')),
      );
    }
  }

  Widget _itemCard(BuildContext context, RecurringItem item) {
    final nextDue = nextRecurringDate(item, DateTime.now());
    final time = TimeOfDay(
      hour: item.reminderHour,
      minute: item.reminderMinute,
    ).format(context);
    return Card(
      color: cardColor(context),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0x1F6C4CF1),
          child: Icon(
            item.type == TxType.expense
                ? Icons.arrow_upward
                : Icons.arrow_downward,
            color: item.type == TxType.expense ? kRed : kGreen,
          ),
        ),
        title: Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${item.frequency.name} • Next ${dateLabel(nextDue)} at $time\n'
          '${item.category} • ${money(item.amountCentavos / 100)}',
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (action) {
            if (action == 'edit') {
              _editItem(context, existing: item);
            } else {
              _deleteItem(context, item);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recurring reminders')),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final items = appState.recurringItems;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0x1F6C4CF1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'These are reminders only. PennyWise will not add a '
                  'transaction until you record it.',
                ),
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                const _EmptyState(
                  icon: Icons.event_repeat,
                  message: 'No recurring reminders yet.',
                )
              else
                ...items.map((item) => _itemCard(context, item)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editItem(context),
        icon: const Icon(Icons.add),
        label: const Text('Add reminder'),
      ),
    );
  }
}

class RecurringItemSheet extends StatefulWidget {
  final RecurringItem? existing;
  const RecurringItemSheet({super.key, this.existing});

  @override
  State<RecurringItemSheet> createState() => _RecurringItemSheetState();
}

class _RecurringItemSheetState extends State<RecurringItemSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late TxType _type;
  late String _category;
  late RecurrenceFrequency _frequency;
  late DateTime _dueDate;
  late TimeOfDay _reminderTime;
  bool _saving = false;
  String? _dueDateError;

  List<CategoryInfo> get _categories =>
      _type == TxType.expense ? expenseCategories : incomeCategories;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _title = TextEditingController(text: item?.title ?? '');
    _amount = TextEditingController(
      text: item == null ? '' : (item.amountCentavos / 100).toStringAsFixed(2),
    );
    _note = TextEditingController(text: item?.note ?? '');
    _type = item?.type ?? TxType.expense;
    _category = item?.category ?? _categories.first.name;
    _frequency = item?.frequency ?? RecurrenceFrequency.monthly;
    final now = DateTime.now();
    _dueDate = item?.dueDate ??
        DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    _reminderTime = TimeOfDay(
      hour: item?.reminderHour ?? 9,
      minute: item?.reminderMinute ?? 0,
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final lastDate = DateTime(now.year + 5, now.month, now.day);
    final initialDate =
        _frequency == RecurrenceFrequency.monthly && _dueDate.day > 28
            ? DateTime(_dueDate.year, _dueDate.month, 28)
            : _dueDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: lastDate,
      selectableDayPredicate: (day) =>
          _frequency != RecurrenceFrequency.monthly || day.day <= 28,
    );
    if (picked != null && mounted) {
      setState(() {
        _dueDate = DateTime(picked.year, picked.month, picked.day);
        _dueDateError = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (picked != null && mounted) setState(() => _reminderTime = picked);
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    if (_frequency == RecurrenceFrequency.monthly && _dueDate.day > 28) {
      setState(() =>
          _dueDateError = 'Choose a monthly date from day 1 through day 28.');
      return;
    }
    final item = RecurringItem(
      id: widget.existing?.id ?? 0,
      title: _title.text.trim(),
      category: _category,
      amountCentavos: parseAmountCentavos(_amount.text)!,
      type: _type,
      frequency: _frequency,
      dueDate: _dueDate,
      reminderHour: _reminderTime.hour,
      reminderMinute: _reminderTime.minute,
      note: _note.text.trim(),
    );
    setState(() => _saving = true);
    final saved = await saveWithStorageFeedback(context, () async {
      if (widget.existing == null) {
        await appState.addRecurringItem(item);
      } else {
        await appState.updateRecurringItem(item);
      }
    });
    if (!saved) {
      if (mounted) setState(() => _saving = false);
      return;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    var reminderScheduled = true;
    if (appState.notifications) {
      reminderScheduled = await appState.syncRecurringReminders();
      if (!reminderScheduled && mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Saved, but the reminder could not be scheduled.'),
          ),
        );
      }
    }
    if (!mounted) return;
    Navigator.pop(context);
    if (!appState.notifications || reminderScheduled) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            appState.notifications
                ? (widget.existing == null
                    ? 'Recurring reminder saved.'
                    : 'Recurring reminder updated.')
                : 'Saved. Turn on Notifications to receive the reminder.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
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
                  isEditing
                      ? 'Edit recurring reminder'
                      : 'New recurring reminder',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<TxType>(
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
                onSelectionChanged: (selection) => setState(() {
                  _type = selection.first;
                  _category = _categories.first.name;
                }),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Please enter a name.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount (₱)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => parseAmountCentavos(value ?? '') == null
                    ? 'Enter a positive amount with up to 2 decimals.'
                    : null,
              ),
              const SizedBox(height: 14),
              const Text('Category',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _categories.map((category) {
                  return ChoiceChip(
                    label: Text(category.name),
                    selected: _category == category.name,
                    onSelected: (_) =>
                        setState(() => _category = category.name),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              SegmentedButton<RecurrenceFrequency>(
                segments: const [
                  ButtonSegment(
                    value: RecurrenceFrequency.weekly,
                    label: Text('Weekly'),
                  ),
                  ButtonSegment(
                    value: RecurrenceFrequency.monthly,
                    label: Text('Monthly'),
                  ),
                ],
                selected: {_frequency},
                onSelectionChanged: (selection) => setState(() {
                  _frequency = selection.first;
                  _dueDateError = null;
                }),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today),
                label: Text('First due: ${dateLabel(_dueDate)}'),
              ),
              if (_dueDateError != null)
                Text(
                  _dueDateError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_frequency == RecurrenceFrequency.monthly)
                Text(
                  'Choose day 1–28 so the reminder occurs every month.',
                  style: TextStyle(color: mutedColor(context), fontSize: 12),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickTime,
                icon: const Icon(Icons.access_time),
                label: Text('Reminder time: ${_reminderTime.format(context)}'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(
                    _saving
                        ? 'SAVING...'
                        : (isEditing ? 'SAVE CHANGES' : 'SAVE REMINDER'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String label;
  final double value;
  final String Function(double) format;

  const _ProfileStat({
    required this.label,
    required this.value,
    required this.format,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CountUp(
          value: value,
          format: format,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: accentColor(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(color: mutedColor(context), fontSize: 12)),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: cardColor(context),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: Icon(icon, color: accentColor(context)),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
