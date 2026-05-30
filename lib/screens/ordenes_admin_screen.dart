// lib/screens/ordenes_admin_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OrdenesAdminScreen extends StatefulWidget {
  const OrdenesAdminScreen({super.key});

  @override
  State<OrdenesAdminScreen> createState() => _OrdenesAdminScreenState();
}

class _OrdenesAdminScreenState extends State<OrdenesAdminScreen> {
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

  Future<void> _updateOrderStatus(String orderId, String newStatus) async {
    try {
      await FirebaseFirestore.instance
          .collection('pedidos')
          .doc(orderId)
          .update({'estado': newStatus});
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Pedido actualizado a $newStatus'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('📦 Órdenes'),
        backgroundColor: Colors.purple,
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
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('pedidos')
            .orderBy('fecha', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          var pedidos = snapshot.data?.docs ?? [];

          if (_selectedFilter != 'todos') {
            pedidos = pedidos.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return data['estado'] == _selectedFilter;
            }).toList();
          }

          if (pedidos.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No hay órdenes'),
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
              final userEmail = data['userEmail'] ?? 'Usuario';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: estadoInfo['color'] as Color,
                    child: Text(estadoInfo['icon'] as String),
                  ),
                  title: Text(
                    'Pedido #${doc.id.length >= 8 ? doc.id.substring(0, 8) : doc.id}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cliente: $userEmail'),
                      Text('Total: \$${total.toStringAsFixed(2)}'),
                      if (fecha != null) Text(_formatDate(fecha.toDate()), style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Dropdown para cambiar estado
                      DropdownButton<String>(
                        value: estado,
                        icon: const Icon(Icons.edit),
                        underline: const SizedBox(),
                        items: ['pendiente', 'preparando', 'enviado', 'entregado'].map((e) {
                          return DropdownMenuItem(value: e, child: Text(e));
                        }).toList(),
                        onChanged: (newStatus) {
                          if (newStatus != null && newStatus != estado) {
                            _updateOrderStatus(doc.id, newStatus);
                          }
                        },
                      ),
                    ],
                  ),
                  children: [
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Productos:', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          ...items.map((item) {
                            final itemData = item as Map<String, dynamic>;
                            return ListTile(
                              leading: const Icon(Icons.icecream, color: Colors.purple),
                              title: Text(itemData['name'] ?? 'Producto'),
                              subtitle: Text('${itemData['quantity']} x \$${itemData['price']}'),
                              trailing: Text('\$${itemData['subtotal']}'),
                            );
                          }).toList(),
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
      selectedColor: Colors.purple[100],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}