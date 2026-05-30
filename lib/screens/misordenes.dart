// lib/screens/misordenes.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MisOrdenesScreen extends StatefulWidget {
  const MisOrdenesScreen({super.key});

  @override
  State<MisOrdenesScreen> createState() => _MisOrdenesScreenState();
}

class _MisOrdenesScreenState extends State<MisOrdenesScreen> {
  String _selectedFilter = 'todos';

  Map<String, dynamic> getEstadoInfo(String estado) {
    switch (estado) {
      case 'pendiente':
        return {'icon': '⏳', 'color': Colors.orange, 'texto': 'Pendiente'};
      case 'preparando':
        return {'icon': '🍳', 'color': Colors.blue, 'texto': 'Preparando'};
      case 'enviado':
        return {'icon': '🚚', 'color': Colors.purple, 'texto': 'Enviado'};
      case 'entregado':
        return {'icon': '✅', 'color': Colors.green, 'texto': 'Entregado'};
      default:
        return {'icon': '📋', 'color': Colors.grey, 'texto': estado};
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(child: Text('Usuario no autenticado'));
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('📋 Mis Órdenes'),
        backgroundColor: Colors.pink,
        foregroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('todos', 'Todos'),
                  const SizedBox(width: 8),
                  _buildFilterChip('pendiente', 'Pendientes'),
                  const SizedBox(width: 8),
                  _buildFilterChip('preparando', 'Preparando'),
                  const SizedBox(width: 8),
                  _buildFilterChip('enviado', 'Enviados'),
                  const SizedBox(width: 8),
                  _buildFilterChip('entregado', 'Entregados'),
                ],
              ),
            ),
          ),
        ),
      ),
      // ✅ SIMPLIFICADO: SIN orderBy para evitar índices
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('pedidos')
            .where('userId', isEqualTo: user.uid)
            .snapshots(),  // ← SIN orderBy
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          var pedidos = snapshot.data?.docs ?? [];

          // Filtrar por estado si es necesario
          if (_selectedFilter != 'todos') {
            pedidos = pedidos.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return data['estado'] == _selectedFilter;
            }).toList();
          }

          // Ordenar en memoria (no necesita índice)
          pedidos.sort((a, b) {
            final fechaA = (a.data() as Map<String, dynamic>)['fecha'] as Timestamp?;
            final fechaB = (b.data() as Map<String, dynamic>)['fecha'] as Timestamp?;
            if (fechaA == null && fechaB == null) return 0;
            if (fechaA == null) return 1;
            if (fechaB == null) return -1;
            return fechaB.toDate().compareTo(fechaA.toDate()); // Más reciente primero
          });

          if (pedidos.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.receipt_long, size: 80, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('No tienes órdenes', style: TextStyle(fontSize: 18, color: Colors.grey)),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      Navigator.pushReplacementNamed(context, '/ordenar');
                    },
                    child: const Text('¡Ordena algo delicioso!'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: pedidos.length,
            itemBuilder: (context, index) {
              final doc = pedidos[index];
              final data = doc.data() as Map<String, dynamic>;
              final estado = data['estado'] ?? 'pendiente';
              final estadoInfo = getEstadoInfo(estado);
              final total = (data['total'] as num?)?.toDouble() ?? 0.0;
              final items = data['items'] as List<dynamic>? ?? [];
              final fecha = data['fecha'] as Timestamp?;

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: estadoInfo['color'] as Color,
                    child: Text(estadoInfo['icon'] as String, style: const TextStyle(fontSize: 20)),
                  ),
                  title: Text(
                    'Pedido #${doc.id.length >= 8 ? doc.id.substring(0, 8) : doc.id}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total: \$${total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      if (fecha != null) Text(_formatDate(fecha.toDate()), style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: (estadoInfo['color'] as Color).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      estadoInfo['texto'] as String,
                      style: TextStyle(color: estadoInfo['color'] as Color, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                  children: [
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Detalles del pedido:', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          ...items.map((item) {
                            final itemData = item as Map<String, dynamic>;
                            return ListTile(
                              leading: const Icon(Icons.icecream, color: Colors.pink),
                              title: Text(itemData['name'] ?? 'Producto'),
                              subtitle: Text('\$${itemData['price']} x ${itemData['quantity']}'),
                              trailing: Text(
                                '\$${itemData['subtotal']?.toStringAsFixed(2) ?? '0'}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            );
                          }).toList(),
                          const Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              Text('\$${total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.pink)),
                            ],
                          ),
                          if (estado == 'entregado')
                            const SizedBox(height: 8),
                          if (estado == 'entregado')
                            const Icon(Icons.check_circle, color: Colors.green, size: 32),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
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
      backgroundColor: Colors.grey[200],
      selectedColor: Colors.pink[100],
      labelStyle: TextStyle(
        color: _selectedFilter == value ? Colors.pink : Colors.grey[700],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}