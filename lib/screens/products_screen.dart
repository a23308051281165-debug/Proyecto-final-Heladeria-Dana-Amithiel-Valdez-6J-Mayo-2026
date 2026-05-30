// lib/screens/products_screen.dart - VERSIÓN CON URLS (sin subida de archivos)
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_button.dart';
import '../widgets/scale_tap.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();
  final _imageUrlController = TextEditingController(); // 👈 NUEVO: para URL
  
  bool _isLoading = false;
  String? _editingId;
  String? _existingImageUrl;

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final productData = {
        'name': _nameController.text.trim(),
        'price': double.parse(_priceController.text),
        'description': _descriptionController.text.trim(),
        'category': _categoryController.text.trim(),
        'imageUrl': _imageUrlController.text.trim(), // 👈 Guardar URL
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (_editingId == null) {
        // Crear nuevo producto
        await FirebaseFirestore.instance.collection('products').add(productData);
      } else {
        // Actualizar producto existente
        await FirebaseFirestore.instance
            .collection('products')
            .doc(_editingId)
            .update(productData);
      }
      
      _clearForm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Producto guardado'), backgroundColor: AppTheme.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e'), backgroundColor: AppTheme.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _clearForm() {
    _nameController.clear();
    _priceController.clear();
    _descriptionController.clear();
    _categoryController.clear();
    _imageUrlController.clear(); // 👈 Limpiar URL
    setState(() {
      _editingId = null;
      _existingImageUrl = null;
    });
  }

  void _editProduct(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    _nameController.text = data['name'] ?? '';
    _priceController.text = data['price']?.toString() ?? '';
    _descriptionController.text = data['description'] ?? '';
    _categoryController.text = data['category'] ?? '';
    _imageUrlController.text = data['imageUrl'] ?? ''; // 👈 Cargar URL existente
    setState(() {
      _editingId = doc.id;
      _existingImageUrl = data['imageUrl'];
    });
  }

  Future<void> _deleteProduct(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🗑️ Eliminar'),
        content: const Text('¿Eliminar este producto?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), 
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      setState(() => _isLoading = true);
      await FirebaseFirestore.instance.collection('products').doc(id).delete();
      setState(() => _isLoading = false);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('🗑️ Producto eliminado'), backgroundColor: AppTheme.warning),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softPink,
      appBar: AppBar(
        title: const Text('🍨 Gestión de Productos'),
      ),
      body: Column(
        children: [
          _buildForm(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text('❌ Error'));
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final products = snapshot.data?.docs ?? [];
                if (products.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.icecream, size: 64, color: AppTheme.grayMedium),
                        SizedBox(height: 16),
                        Text('No hay productos registrados'),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final doc = products[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return _buildProductListItem(doc, data, index);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductListItem(DocumentSnapshot doc, Map<String, dynamic> data, int index) {
    final hasImage = data['imageUrl'] != null && data['imageUrl'].toString().isNotEmpty;
    
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: hasImage
              ? Image.network(
                  data['imageUrl'],
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 50,
                    height: 50,
                    color: AppTheme.grayLight,
                    child: Icon(Icons.broken_image, color: AppTheme.grayMedium),
                  ),
                )
              : Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryPink.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.icecream, color: AppTheme.primaryPink),
                ),
        ),
        title: Text(
          data['name'] ?? 'Sin nombre',
          style: AppTheme.textTheme.titleLarge,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(data['category'] ?? '', style: AppTheme.textTheme.bodyMedium),
            Text(
              '\$${data['price']?.toStringAsFixed(2) ?? '0.00'}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryPink),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTap(
              onTap: () => _editProduct(doc),
              child: const Icon(Icons.edit, color: Colors.blue, size: 28),
            ),
            const SizedBox(width: 8),
            ScaleTap(
              onTap: () => _deleteProduct(doc.id),
              child: const Icon(Icons.delete, color: AppTheme.error, size: 28),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 250.ms, delay: (50 * index).ms);
  }

  Widget _buildForm() {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _editingId == null ? '➕ Nuevo Producto' : '✏️ Editar Producto',
                style: AppTheme.textTheme.headlineMedium?.copyWith(color: AppTheme.primaryPink),
              ),
              const SizedBox(height: 16),
              
              // 👈 CAMPO PARA URL DE IMAGEN
              TextFormField(
                controller: _imageUrlController,
                decoration: const InputDecoration(
                  labelText: 'URL de la imagen',
                  hintText: 'https://ejemplo.com/imagen.jpg',
                  prefixIcon: Icon(Icons.image),
                  helperText: 'Pega una URL de imagen de internet',
                ),
              ),
              
              // 👈 Vista previa de la imagen
              if (_imageUrlController.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      _imageUrlController.text,
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 150,
                        color: AppTheme.grayLight,
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.broken_image, size: 40),
                              SizedBox(height: 8),
                              Text('URL inválida o imagen no disponible'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              
              const SizedBox(height: 16),
              
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del Helado',
                  prefixIcon: Icon(Icons.icecream),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Ingresa el nombre' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(
                  labelText: 'Precio',
                  prefixIcon: Icon(Icons.attach_money),
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Ingresa el precio';
                  if (double.tryParse(v) == null) return 'Precio inválido';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  prefixIcon: Icon(Icons.category),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Ingresa la categoría' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  prefixIcon: Icon(Icons.description),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              GradientButton(
                text: _editingId == null ? '💾 GUARDAR' : '🔄 ACTUALIZAR',
                icon: _editingId == null ? Icons.save : Icons.update,
                isLoading: _isLoading,
                onPressed: _saveProduct,
              ),
              if (_editingId != null)
                TextButton(
                  onPressed: _clearForm,
                  child: const Text('❌ Cancelar', style: TextStyle(color: AppTheme.error)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }
}