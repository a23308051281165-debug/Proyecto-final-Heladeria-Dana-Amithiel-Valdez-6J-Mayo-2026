// lib/screens/clientes_admin_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_search_bar.dart';

class ClientesAdminScreen extends StatefulWidget {
  const ClientesAdminScreen({super.key});

  @override
  State<ClientesAdminScreen> createState() => _ClientesAdminScreenState();
}

class _ClientesAdminScreenState extends State<ClientesAdminScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'todos';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softPink,
      appBar: AppBar(
        title: const Text('👥 Clientes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {}),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: CustomSearchBar(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase();
                    });
                  },
                  hintText: 'Buscar cliente...',  
                ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildFilterChip('todos', 'Todos'),
                const SizedBox(width: 8),
                _buildFilterChip('admin', 'Admins'),
                const SizedBox(width: 8),
                _buildFilterChip('cliente', 'Clientes'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('usuarios')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                var clientes = snapshot.data?.docs ?? [];

                if (_selectedFilter != 'todos') {
                  clientes = clientes.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return data['rol'] == _selectedFilter;
                  }).toList();
                }

                if (_searchQuery.isNotEmpty) {
                  clientes = clientes.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final email = (data['email'] ?? '').toLowerCase();
                    final nombre = (data['nombre'] ?? '').toLowerCase();
                    return email.contains(_searchQuery) || nombre.contains(_searchQuery);
                  }).toList();
                }

                if (clientes.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people, size: 64, color: AppTheme.grayMedium),
                        SizedBox(height: 16),
                        Text('No hay clientes registrados'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: clientes.length,
                  itemBuilder: (context, index) {
                    final doc = clientes[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final rol = data['rol'] ?? 'cliente';
                    final email = data['email'] ?? 'Sin email';
                    final nombre = data['nombre'] ?? email.split('@')[0];
                    final fecha = data['fecha_registro'] as Timestamp?;

                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: rol == 'admin' ? AppTheme.error : AppTheme.success,
                          child: Text(
                            nombre.isNotEmpty ? nombre[0].toUpperCase() : '?',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(
                          nombre,
                          style: AppTheme.textTheme.titleLarge,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(email, style: AppTheme.textTheme.bodyMedium),
                            if (fecha != null)
                              Text(
                                'Registrado: ${_formatDate(fecha.toDate())}',
                                style: const TextStyle(fontSize: 11, color: AppTheme.grayMedium),
                              ),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: rol == 'admin' ? AppTheme.error : AppTheme.success,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            rol == 'admin' ? 'ADMIN' : 'CLIENTE',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ).animate().fadeIn(duration: 250.ms, delay: (50 * index).ms);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    return FilterChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
      },
      backgroundColor: AppTheme.grayLight,
      selectedColor: AppTheme.primaryPink.withOpacity(0.2),
      labelStyle: TextStyle(
        color: _selectedFilter == value ? AppTheme.primaryPink : AppTheme.grayMedium,
        fontWeight: _selectedFilter == value ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
