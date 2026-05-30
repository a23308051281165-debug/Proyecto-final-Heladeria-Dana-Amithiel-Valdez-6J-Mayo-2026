// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';  // 👈 IMPORTAR EL TEMA
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/products_screen.dart';
import 'screens/client_products_screen.dart';
import 'screens/ordenar.dart';
import 'screens/misordenes.dart';
import 'screens/metododepago.dart';
import 'screens/sucursales.dart';
import 'screens/admin_home_screen.dart';
import 'screens/clientes_admin_screen.dart';
import 'screens/sucursales_admin_screen.dart';
import 'screens/ordenes_admin_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Heladería',
      theme: AppTheme.lightTheme,  // 👈 APLICAR TEMA MODERNO
      debugShowCheckedModeBanner: false,
      initialRoute: '/login',
      routes: {
        '/login': (context) => LoginScreen(),
        '/home': (context) => HomeScreen(),
        '/products': (context) => ProductsScreen(),
        '/client_products': (context) => ClientProductsScreen(),
        '/ordenar': (context) => OrdenarScreen(),
        '/misordenes': (context) => MisOrdenesScreen(),
        '/metodopago': (context) => MetodoPagoScreen(),
        '/sucursales': (context) => SucursalesScreen(),
        '/admin_home': (context) => const AdminHomeScreen(),
        '/clientes_admin': (context) => const ClientesAdminScreen(),
        '/sucursales_admin': (context) => const SucursalesAdminScreen(),
        '/ordenes_admin': (context) => const OrdenesAdminScreen(),
      },
    );
  }
}