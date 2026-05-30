// lib/screens/client_products_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_button.dart';
import '../widgets/custom_search_bar.dart';

class ClientProductsScreen extends StatefulWidget {
  const ClientProductsScreen({super.key});

  @override
  State<ClientProductsScreen> createState() => _ClientProductsScreenState();
}

class _ClientProductsScreenState extends State<ClientProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  Future<void> _addToCart(Map<String, dynamic> product) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes iniciar sesión'), backgroundColor: AppTheme.error),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('carrito').add({
        'userId': user.uid,
        'productId': product['id'],
        'name': product['name'],
        'price': product['price'],
        'quantity': 1,
        'addedAt': FieldValue.serverTimestamp(),
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ ${product['name']} agregado al carrito'),
            backgroundColor: AppTheme.success,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e'), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softPink,
      appBar: AppBar(
        title: const Text('🍨 Nuestros Helados'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Carrito - Próximamente')),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: CustomSearchBar(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
              hintText: 'Buscar helados...',
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, size: 64, color: AppTheme.error),
                        const SizedBox(height: 16),
                        Text('Error: ${snapshot.error}'),
                      ],
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Cargando helados...'),
                      ],
                    ),
                  );
                }

                var products = snapshot.data?.docs ?? [];
                
                if (_searchQuery.isNotEmpty) {
                  products = products.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final name = data['name']?.toLowerCase() ?? '';
                    final category = data['category']?.toLowerCase() ?? '';
                    return name.contains(_searchQuery) || category.contains(_searchQuery);
                  }).toList();
                }
                
                if (products.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.icecream, size: 64, color: AppTheme.grayMedium),
                        const SizedBox(height: 16),
                        const Text('No hay productos disponibles'),
                        const SizedBox(height: 8),
                        Text('Vuelve más tarde', style: TextStyle(color: AppTheme.grayMedium)),
                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.7,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final doc = products[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return _buildProductCard(doc.id, data, index);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ✅ CORREGIDO: Este método debe estar DENTRO de la clase
  Widget _buildProductCard(String id, Map<String, dynamic> data, int index) {
    final hasImage = data['imageUrl'] != null && data['imageUrl'].isNotEmpty;
    
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Imagen del producto
          Container(
            height: 140,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              image: hasImage
                  ? DecorationImage(
                      image: NetworkImage(data['imageUrl']),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: !hasImage
                ? Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppTheme.primaryPink.withOpacity(0.3),
                          AppTheme.lightPink.withOpacity(0.5),
                        ],
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.icecream,
                        size: 64,
                        color: AppTheme.primaryPink,
                      ),
                    ),
                  )
                : null,
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data['name'] ?? 'Sin nombre',
                  style: AppTheme.textTheme.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  data['category'] ?? 'Sin categoría',
                  style: AppTheme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  '\$${data['price']?.toStringAsFixed(2) ?? '0.00'}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryPink,
                  ),
                ),
                const SizedBox(height: 12),
                GradientButton(
                  text: 'Agregar',
                  icon: Icons.add_shopping_cart,
                  onPressed: () => _addToCart({
                    'id': id,
                    'name': data['name'],
                    'price': data['price'],
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms, delay: (50 * index).ms).slideY(
          begin: 0.2,
          end: 0,
          curve: Curves.easeOutCubic,
        );
  }
}