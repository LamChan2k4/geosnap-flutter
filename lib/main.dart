import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_constants.dart';
import 'data/services/gps_service.dart';
import 'data/services/ml_service.dart';
import 'data/services/supabase_service.dart';
import 'viewmodels/sample_viewmodel.dart';
import 'views/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    publishableKey: AppConstants.supabaseAnonKey,
  );

  final mlService = MlService();
  await mlService.init(); // Đổi thành tên hàm init trong ml_service.dart nếu khác

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SampleViewModel(
            mlService: mlService,
            gpsService: GpsService(),
            supabaseService: SupabaseService(),
          ),
        ),
      ],
      child: const GeoSnapApp(),
    ),
  );
}

class GeoSnapApp extends StatelessWidget {
  const GeoSnapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GeoSnap AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}