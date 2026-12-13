import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/admin.dart';
import 'screens/entry.dart';
import 'screens/guest.dart';
import 'screens/owner.dart';
import 'screens/staff.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent));
  await store.load();
  runApp(const AslidaApp());
}

/// Rolga mos asosiy oyna.
Widget homeFor(Role? r) => switch (r) {
  null => const RolePage(),
  Role.guest => const GuestShell(),
  Role.owner => const OwnerShell(),
  Role.staff => const StaffShell(),
  Role.admin => const AdminPage(),
};

class AslidaApp extends StatefulWidget {
  const AslidaApp({super.key, this.home = const SplashPage()});
  final Widget home;
  @override
  State<AslidaApp> createState() => _AslidaAppState();
}

class _AslidaAppState extends State<AslidaApp> {
  late final AppLifecycleListener life;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    life = AppLifecycleListener(onResume: start, onPause: () => timer?.cancel());
    if (store.persist) start();
  }

  // Ilova ochiq paytida yangi baho va topshiriqlar o‘zi chiqib turadi.
  void start() {
    timer?.cancel();
    store.refresh();
    timer = Timer.periodic(const Duration(seconds: 45), (_) => store.refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ASLIDA',
    scaffoldMessengerKey: messenger,
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Manrope',
      colorScheme: ColorScheme.fromSeed(seedColor: C.teal, primary: C.navy, surface: Colors.white),
      scaffoldBackgroundColor: C.bg,
    ),
    builder: (_, child) => AnnotatedRegion(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: child!,
    ),
    home: widget.home,
  );
}
