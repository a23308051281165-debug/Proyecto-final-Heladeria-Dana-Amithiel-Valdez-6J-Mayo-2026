// lib/screens/ordenar.dart - VERSIÓN CORREGIDA (con imágenes)
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_button.dart';
import '../widgets/scale_tap.dart';

class OrdenarScreen extends StatefulWidget {
  const OrdenarScreen({super.key});

  @override
  State<OrdenarScreen> createState() => _OrdenarScreenState();
}

class _OrdenarScreenState extends State<OrdenarScreen> {
  final Map<String, CartItem> _cart = {};
  bool _isLoading = false;
  double _total = 0.0;
  String _selectedCategory = 'Todos';

  final List<String> _categories = ['Todos'];

  @override
  void initState() {
    super.initState();
    _loadCartFromStorage();
  }

  void _saveCartToStorage() {}
  void _loadCartFromStorage() {}

  Future<void> _addToCart(String productId, String productName, double price) async {
    setState(() {
      if (_cart.containsKey(productId)) {
        final currentItem = _cart[productId]!;
        _cart[productId] = CartItem(
          name: productName,
          price: price,
          quantity: currentItem.quantity + 1,
        );
      } else {
        _cart[productId] = CartItem(
          name: productName,
          price: price,
          quantity: 1,
        );
      }
      _total += price;
    });
    
    _saveCartToStorage();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ $productName agregado al carrito'),
        duration: const Duration(seconds: 1),
        backgroundColor: AppTheme.success,
      ),
    );
  }

  void _removeFromCart(String productId) {
    setState(() {
      if (_cart.containsKey(productId)) {
        final currentItem = _cart[productId]!;
        if (currentItem.quantity == 1) {
          _total -= currentItem.price;
          _cart.remove(productId);
        } else {
          _total -= currentItem.price;
          _cart[productId] = CartItem(
            name: currentItem.name,
            price: currentItem.price,
            quantity: currentItem.quantity - 1,
          );
        }
      }
    });
    _saveCartToStorage();
  }

  void _updateQuantity(String productId, int newQuantity, double price) {
    setState(() {
      final currentItem = _cart[productId];
      if (currentItem != null) {
        final quantityDiff = newQuantity - currentItem.quantity;
        _total += price * quantityDiff;
        
        if (newQuantity <= 0) {
          _cart.remove(productId);
        } else {
          _cart[productId] = CartItem(
            name: currentItem.name,
            price: price,
            quantity: newQuantity,
          );
        }
      }
    });
    _saveCartToStorage();
  }

  Future<void> _syncCartWithFirestore() async {
    if (_cart.isEmpty) return;
    
    double newTotal = 0;
    bool pricesChanged = false;
    
    for (var entry in _cart.entries) {
      final productDoc = await FirebaseFirestore.instance
          .collection('products')
          .doc(entry.key)
          .get();
      
      if (productDoc.exists) {
        final data = productDoc.data() as Map<String, dynamic>;
        final currentPrice = (data['price'] as num).toDouble();
        final cartItem = entry.value;
        
        if (cartItem.price != currentPrice) {
          pricesChanged = true;
          _cart[entry.key] = CartItem(
            name: cartItem.name,
            price: currentPrice,
            quantity: cartItem.quantity,
          );
        }
        newTotal += currentPrice * cartItem.quantity;
      }
    }
    
    if (pricesChanged && mounted) {
      setState(() {
        _total = newTotal;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Los precios han sido actualizados'),
          backgroundColor: AppTheme.warning,
        ),
      );
    }
  }

  Future<void> _confirmOrder() async {
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🛒 Agrega productos al carrito primero'),
          backgroundColor: AppTheme.warning,
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔐 Por favor, inicia sesión nuevamente'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      List<Map<String, dynamic>> orderItems = [];
      double total = 0;

      for (var entry in _cart.entries) {
        final productDoc = await FirebaseFirestore.instance
            .collection('products')
            .doc(entry.key)
            .get();

        if (!productDoc.exists) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('❌ El producto "${entry.value.name}" ya no está disponible'),
                backgroundColor: AppTheme.error,
              ),
            );
          }
          setState(() => _isLoading = false);
          return;
        }

        final data = productDoc.data() as Map<String, dynamic>;
        final price = (data['price'] as num).toDouble();
        final subtotal = price * entry.value.quantity;
        total += subtotal;

        orderItems.add({
          'productId': entry.key,
          'name': data['name'],
          'price': price,
          'quantity': entry.value.quantity,
          'subtotal': subtotal,
        });
      }

      await FirebaseFirestore.instance.collection('pedidos').add({
        'userId': user.uid,
        'userEmail': user.email,
        'userName': user.displayName ?? 'Cliente',
        'items': orderItems,
        'total': total,
        'estado': 'pendiente',
        'fecha': FieldValue.serverTimestamp(),
        'fechaActualizacion': FieldValue.serverTimestamp(),
      });

      _cart.clear();
      setState(() => _total = 0.0);
      _saveCartToStorage();
if (mounted) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('🎉 Pedido realizado con éxito'),
      backgroundColor: AppTheme.success,
      duration: Duration(seconds: 2),
    ),
  );
}
    } catch (e) {
      print('Error al confirmar pedido: $e');
      if (mounted) {
        String errorMessage = 'Error al procesar el pedido';
        if (e.toString().contains('permission-denied')) {
          errorMessage = '❌ Error de permisos. Por favor, contacta al administrador.';
        } else if (e.toString().contains('unauthenticated')) {
          errorMessage = '🔐 Sesión expirada. Por favor, inicia sesión nuevamente.';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: AppTheme.error,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softPink,
      appBar: AppBar(
        title: const Text('🍨 '),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () => _syncCartWithFirestore(),
            tooltip: 'Sincronizar precios',
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: () {
                  _showCartDialog();
                },
              ),
              if (_cart.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: AppTheme.error,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    child: Text(
                      '${_cart.values.fold(0, (sum, item) => sum + item.quantity)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Barra de categorías
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                return FilterChip(
                  label: Text(category),
                  selected: _selectedCategory == category,
                  onSelected: (selected) {
                    setState(() {
                      _selectedCategory = category;
                    });
                  },
                  backgroundColor: AppTheme.grayLight,
                  selectedColor: AppTheme.primaryPink.withOpacity(0.2),
                  labelStyle: TextStyle(
                    color: _selectedCategory == category ? AppTheme.primaryPink : AppTheme.grayMedium,
                    fontWeight: _selectedCategory == category ? FontWeight.bold : FontWeight.normal,
                  ),
                );
              },
            ),
          ),
          // Lista de productos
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
                  return const Center(child: CircularProgressIndicator());
                }

                var products = snapshot.data?.docs ?? [];

                if (_selectedCategory != 'Todos') {
                  products = products.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final category = data['category'] ?? '';
                    return category == _selectedCategory;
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
                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.7,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final doc = products[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final productId = doc.id;
                    final name = data['name'] ?? 'Sin nombre';
                    final price = (data['price'] as num?)?.toDouble() ?? 0.0;
                    final description = data['description'] ?? '';
                    final category = data['category'] ?? 'General';
                    final imageUrl = data['imageUrl'] ?? '';
                    final quantity = _cart[productId]?.quantity ?? 0;

                    return _buildProductCard(
                      productId: productId,
                      name: name,
                      price: price,
                      description: description,
                      category: category,
                      imageUrl: imageUrl,
                      quantity: quantity,
                      index: index,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: _cart.isNotEmpty
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.white,
                boxShadow: AppTheme.softShadow,
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_cart.values.fold(0, (sum, item) => sum + item.quantity)} productos',
                            style: AppTheme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Total: \$${_total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryPink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _isLoading
                        ? const CircularProgressIndicator()
                        : GradientButton(
                            text: 'Confirmar Pedido',
                            icon: Icons.check_circle,
                            onPressed: _confirmOrder,
                          ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  // ✅ PRODUCT CARD CON IMAGENES
  Widget _buildProductCard({
    required String productId,
    required String name,
    required double price,
    required String description,
    required String category,
    required String imageUrl,
    required int quantity,
    required int index,
  }) {
    final hasImage = imageUrl.isNotEmpty;
    
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // IMAGEN DEL PRODUCTO (como en client_products_screen)
          Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              image: hasImage
                  ? DecorationImage(
                      image: NetworkImage(imageUrl),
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
                        size: 60,
                        color: AppTheme.primaryPink,
                      ),
                    ),
                  )
                : null,
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTheme.textTheme.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  category,
                  style: AppTheme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${price.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryPink,
                  ),
                ),
                if (description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      description,
                      style: AppTheme.textTheme.bodyMedium?.copyWith(fontSize: 10),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (quantity > 0)
                      Row(
                        children: [
                          ScaleTap(
                            onTap: () => _updateQuantity(productId, quantity - 1, price),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppTheme.error.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.remove, size: 20, color: AppTheme.error),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryPink,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$quantity',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ScaleTap(
                            onTap: () => _addToCart(productId, name, price),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppTheme.success.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.add, size: 20, color: AppTheme.success),
                            ),
                          ),
                        ],
                      )
                    else
                      Expanded(
                        child: GradientButton(
                          text: 'Agregar',
                          icon: Icons.add_shopping_cart,
                          height: 36,
                          onPressed: () => _addToCart(productId, name, price),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 250.ms, delay: (50 * index).ms).slideY(
          begin: 0.2,
          end: 0,
          curve: Curves.easeOutCubic,
        );
  }

  void _showCartDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: AppTheme.white,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateBottomSheet) {
            return Container(
              padding: const EdgeInsets.all(16),
              height: MediaQuery.of(context).size.height * 0.8,
              child: Column(
                children: [
                  const Text(
                    '🛒 Mi Carrito',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const Divider(),
                  Expanded(
                    child: _cart.isEmpty
                        ? const Center(
                            child: Text('El carrito está vacío'),
                          )
                        : ListView(
                            children: _cart.entries.map((entry) {
                              final item = entry.value;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: Icon(Icons.icecream, color: AppTheme.primaryPink),
                                  title: Text(item.name, style: AppTheme.textTheme.titleMedium),
                                  subtitle: Text('\$${item.price.toStringAsFixed(2)} x ${item.quantity}'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '\$${(item.price * item.quantity).toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold, 
                                          color: AppTheme.primaryPink
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Row(
                                        children: [
                                          ScaleTap(
                                            onTap: () {
                                              _updateQuantity(entry.key, item.quantity - 1, item.price);
                                              setState(() {});
                                              setStateBottomSheet(() {});
                                            },
                                            child: const Icon(Icons.remove_circle, color: AppTheme.error),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${item.quantity}',
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(width: 4),
                                          ScaleTap(
                                            onTap: () {
                                              _addToCart(entry.key, item.name, item.price);
                                              setState(() {});
                                              setStateBottomSheet(() {});
                                            },
                                            child: const Icon(Icons.add_circle, color: AppTheme.success),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total:',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '\$${_total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryPink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GradientButton(
                    text: 'Confirmar Pedido',
                    icon: Icons.check_circle,
                    width: double.infinity,
                    onPressed: () {
                      Navigator.pop(context);
                      _confirmOrder();
                    },
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Seguir comprando'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class CartItem {
  final String name;
  final double price;
  final int quantity;

  CartItem({
    required this.name,
    required this.price,
    required this.quantity,
  });
}
