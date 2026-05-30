// lib/screens/sucursales.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SucursalesScreen extends StatefulWidget {
  const SucursalesScreen({super.key});

  @override
  State<SucursalesScreen> createState() => _SucursalesScreenState();
}

class _SucursalesScreenState extends State<SucursalesScreen> {
  String _selectedCity = 'todas';

  final List<String> _cities = ['todas'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('🏪 Sucursales'),
        backgroundColor: Colors.pink,
        foregroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            height: 50,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _cities.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final city = _cities[index];
                return FilterChip(
                  label: Text(city == 'todas' ? 'Todas' : city),
                  selected: _selectedCity == city,
                  onSelected: (selected) {
                    setState(() {
                      _selectedCity = city;
                    });
                  },
                  backgroundColor: Colors.grey[200],
                  selectedColor: Colors.pink[100],
                  labelStyle: TextStyle(
                    color: _selectedCity == city ? Colors.pink : Colors.grey[700],
                  ),
                );
              },
            ),
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('sucursales')
            .snapshots(),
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
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          var sucursales = snapshot.data?.docs ?? [];

          if (sucursales.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.store, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No hay sucursales registradas',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: sucursales.length,
            itemBuilder: (context, index) {
              final doc = sucursales[index];
              final data = doc.data() as Map<String, dynamic>;
              final nombre = data['nombre'] ?? 'Sucursal';
              final direccion = data['direccion'] ?? 'Dirección no disponible';
              final telefono = data['telefono'] ?? 'Sin teléfono';
              final horario = data['horario'] ?? 'Horario no disponible';
              final latitud = data['latitud'] as double?;
              final longitud = data['longitud'] as double?;

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.pink,
                    child: const Icon(Icons.store, color: Colors.white),
                  ),
                  title: Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(direccion),
                  children: [
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInfoRow(Icons.place, direccion),
                          const SizedBox(height: 8),
                          _buildInfoRow(Icons.phone, telefono),
                          const SizedBox(height: 8),
                          _buildInfoRow(Icons.access_time, horario),
                          const SizedBox(height: 16),
                          if (latitud != null && longitud != null)
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  // Abrir mapa
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Abrir en Google Maps - Próximamente'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.map),
                                label: const Text('Ver en mapa'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.pink,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ),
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

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.pink),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    );
  }
}