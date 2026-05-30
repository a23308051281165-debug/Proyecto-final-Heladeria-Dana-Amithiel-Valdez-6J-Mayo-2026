// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_button.dart';
import '../widgets/scale_tap.dart';
import 'products_screen.dart';
import 'client_products_screen.dart';
import 'ordenar.dart';
import 'misordenes.dart';
import 'metododepago.dart';
import 'sucursales.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
  String _currentTitle = 'Inicio';
  Widget _currentScreen = const ClientProductsScreen();
  User? _currentUser;
  String _userName = 'Cargando...';

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    if (_currentUser != null) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('usuarios')
            .doc(_currentUser!.uid)
            .get();
        
        if (userDoc.exists) {
          setState(() {
            _userName = userDoc.get('nombre') ?? _currentUser!.email!.split('@')[0];
          });
        } else {
          setState(() {
            _userName = _currentUser!.email!.split('@')[0];
          });
        }
      } catch (e) {
        setState(() {
          _userName = _currentUser!.email!.split('@')[0];
        });
      }
    }
  }

  void _navigateToScreen(int index, String title, Widget screen) {
    setState(() {
      _selectedIndex = index;
      _currentTitle = title;
      _currentScreen = screen;
    });
    Navigator.pop(context);
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(_currentTitle),
        leading: IconButton(
          icon: const Icon(Icons.menu, size: 28),
          onPressed: () {
            _scaffoldKey.currentState?.openDrawer();
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      drawer: Drawer(
        child: Container(
          color: AppTheme.white,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleAvatar(
                      radius: 35,
                      backgroundColor: Colors.white,
                      child: Icon(
                        Icons.person,
                        size: 40,
                        color: AppTheme.primaryPink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _userName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _currentUser?.email ?? 'sin correo',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _buildDrawerItem(
                icon: Icons.person,
                title: 'Mi Cuenta',
                index: 0,
                onTap: () => _navigateToScreen(
                  0,
                  'Mi Cuenta',
                  _buildMiCuentaScreen(),
                ),
              ),
              _buildDrawerItem(
                icon: Icons.restaurant_menu,
                title: 'Ordenar',
                index: 1,
                onTap: () => _navigateToScreen(
                  1,
                  'Ordenar',
                  const OrdenarScreen(),
                ),
              ),
              _buildDrawerItem(
                icon: Icons.receipt_long,
                title: 'Mis Órdenes',
                index: 2,
                onTap: () => _navigateToScreen(
                  2,
                  'Mis Órdenes',
                  const MisOrdenesScreen(),
                ),
              ),
              _buildDrawerItem(
                icon: Icons.payment,
                title: 'Método de Pago',
                index: 3,
                onTap: () => _navigateToScreen(
                  3,
                  'Método de Pago',
                  const MetodoPagoScreen(),
                ),
              ),
              _buildDrawerItem(
                icon: Icons.store,
                title: 'Sucursales',
                index: 4,
                onTap: () => _navigateToScreen(
                  4,
                  'Sucursales',
                  const SucursalesScreen(),
                ),
              ),
              const Divider(),
              _buildDrawerItem(
                icon: Icons.exit_to_app,
                title: 'Cerrar Sesión',
                index: 5,
                isLogout: true,
                onTap: _logout,
              ),
            ],
          ),
        ),
      ),
      body: _currentScreen,
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required int index,
    required VoidCallback onTap,
    bool isLogout = false,
  }) {
    return ScaleTap(
      onTap: onTap,
      child: ListTile(
        leading: Icon(
          icon,
          color: isLogout ? AppTheme.error : AppTheme.primaryPink,
          size: 28,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: _selectedIndex == index && !isLogout
                ? FontWeight.bold
                : FontWeight.normal,
            color: isLogout ? AppTheme.error : AppTheme.grayDark,
          ),
        ),
        trailing: _selectedIndex == index && !isLogout
            ? Icon(Icons.check, color: AppTheme.primaryPink)
            : null,
      ),
    );
  }

  Widget _buildMiCuentaScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppTheme.primaryGradient,
              boxShadow: AppTheme.mediumShadow,
            ),
            child: const Icon(
              Icons.person,
              size: 60,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.email, color: AppTheme.primaryPink),
                    title: const Text('Correo electrónico'),
                    subtitle: Text(_currentUser?.email ?? 'No disponible'),
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(Icons.badge, color: AppTheme.primaryPink),
                    title: const Text('Nombre de usuario'),
                    subtitle: Text(_userName),
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(Icons.calendar_today, color: AppTheme.primaryPink),
                    title: const Text('Miembro desde'),
                    subtitle: const Text('Próximamente'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}