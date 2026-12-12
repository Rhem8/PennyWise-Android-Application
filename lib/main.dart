import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:path/path.dart' as p;
// sqflite also exports a class called Transaction, which clashes with ours
import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

part 'src/core.dart';
part 'src/ui_helpers.dart';
part 'src/ui_components.dart';
part 'src/auth_screens.dart';
part 'src/transaction_screens.dart';
part 'src/reports_profile_screens.dart';

Future<void> main() async {
  // Initialize persistent state before rendering the first frame.
  WidgetsFlutterBinding.ensureInitialized();
  await reminderService.initialize();
  await appState.load();
  runApp(const PennyWiseApp());
}
