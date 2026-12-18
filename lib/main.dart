import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'data/database/app_database.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final directory = await getApplicationSupportDirectory();
  final databaseFile = File(p.join(directory.path, 'hotelgest.sqlite'));
  final database = AppDatabase(NativeDatabase(databaseFile));

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        databasePathProvider.overrideWithValue(databaseFile.path),
      ],
      child: const HotelGestApp(),
    ),
  );
}
