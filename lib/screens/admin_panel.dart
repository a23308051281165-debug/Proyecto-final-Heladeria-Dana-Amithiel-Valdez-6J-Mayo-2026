// lib/screens/admin_panel.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../widgets/scale_tap.dart';

class AdminPanel extends StatelessWidget {
  const AdminPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de Administración'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.softPink,
              Colors.white,
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppTheme.primaryGradient,
                    boxShadow: AppTheme.mediumShadow,
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings,
                    size: 60,
                    color: Colors.white,
                  ),
                ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),
                const SizedBox(height: 24),
                Text(
                  '¡Bienvenido, Administrador!',
                  style: AppTheme.textTheme.displayLarge,
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 200.ms),
                const SizedBox(height: 12),
                Text(
                  'Gestiona tu negocio desde aquí',
                  style: AppTheme.textTheme.bodyLarge?.copyWith(color: AppTheme.grayMedium),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 300.ms),
                const SizedBox(height: 48),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      _buildMenuItem(
                        context,
                        icon: Icons.inventory,
                        title: 'Gestionar Productos',
                        subtitle: 'Agregar, editar o eliminar productos',
                        color: AppTheme.primaryPink,
                        onTap: () {
                          Navigator.pushNamed(context, '/products');
                        },
                      ).animate().fadeIn(delay: 400.ms).slideX(begin: -0.2),
                      const Divider(height: 0),
                      _buildMenuItem(
                        context,
                        icon: Icons.receipt,
                        title: 'Ver Pedidos',
                        subtitle: 'Administrar pedidos de clientes',
                        color: AppTheme.primaryPink,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Gestión de pedidos - Próximamente')),
                          );
                        },
                      ).animate().fadeIn(delay: 500.ms).slideX(begin: -0.2),
                      const Divider(height: 0),
                      _buildMenuItem(
                        context,
                        icon: Icons.people,
                        title: 'Ver Clientes',
                        subtitle: 'Lista de clientes registrados',
                        color: AppTheme.primaryPink,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Gestión de clientes - Próximamente')),
                          );
                        },
                      ).animate().fadeIn(delay: 600.ms).slideX(begin: -0.2),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ScaleTap(
      onTap: onTap,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: AppTheme.textTheme.titleLarge),
        subtitle: Text(subtitle, style: AppTheme.textTheme.bodyMedium),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      ),
    );
  }
}