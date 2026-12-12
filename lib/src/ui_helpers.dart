part of '../main.dart';

// ============================================================
// HELPERS
// ============================================================
String money(double amount) {
  final parts = amount.toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => ',',
  );
  return '₱$whole.${parts[1]}';
}

Future<bool> saveWithStorageFeedback(
  BuildContext context,
  Future<void> Function() save,
) async {
  try {
    await save();
    return true;
  } on DatabaseException catch (exception, stackTrace) {
    FlutterError.reportError(FlutterErrorDetails(
      exception: exception,
      stack: stackTrace,
      library: 'local financial data',
    ));
  } on PlatformException catch (exception, stackTrace) {
    FlutterError.reportError(FlutterErrorDetails(
      exception: exception,
      stack: stackTrace,
      library: 'local financial data',
    ));
  }
  if (context.mounted) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(
        content: Text(
          'Could not save your changes. Check device storage and try again.',
        ),
      ),
    );
  }
  return false;
}

Future<void> changeNotificationsWithFeedback(
  BuildContext context,
  bool enabled,
) async {
  var changed = false;
  final saved = await saveWithStorageFeedback(context, () async {
    changed = await appState.setNotifications(enabled);
  });
  if (!saved || !context.mounted) return;
  final message = changed
      ? (enabled ? 'Recurring reminders are on.' : 'Notifications are off.')
      : (enabled
          ? 'Notifications were not enabled. Allow notification permission and try again.'
          : 'Notifications are off, but some reminders may not have been canceled.');
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String dateLabel(DateTime d) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return '${months[d.month - 1]} ${d.day}, ${d.year}';
}

String monthLabel(DateTime d) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];
  return '${months[d.month - 1]} ${d.year}';
}

String greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 18) return 'Good afternoon';
  return 'Good evening';
}

Color cardColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF1E1B2E)
        : Colors.white;

Color mutedColor(BuildContext context) =>
    Theme.of(context).colorScheme.onSurfaceVariant;

Color accentColor(BuildContext context) =>
    Theme.of(context).colorScheme.primary;

bool reduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

Duration motionDuration(BuildContext context, Duration duration) =>
    reduceMotion(context) ? Duration.zero : duration;

Widget sectionTitle(String text) => Text(
      text,
      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
    );

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: kPurple, brightness: b);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? kDarkBg : kLightBg,
    cardTheme: CardThemeData(
      color: dark ? const Color(0xFF1E1B2E) : Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kPurple,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

// Route transition used when moving between screens.
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: WidgetsBinding.instance.platformDispatcher
              .accessibilityFeatures.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 180),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) => WidgetsBinding.instance
              .platformDispatcher.accessibilityFeatures.disableAnimations
          ? child
          : FadeTransition(
              opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
              child: child,
            ),
    );

// AnimatedSwitcher centers things by default, which looks wrong for text
// and chips that should hug the left edge.
Widget leftLayout(Widget? current, List<Widget> previous) => Stack(
      alignment: Alignment.topLeft,
      children: [...previous, if (current != null) current],
    );
