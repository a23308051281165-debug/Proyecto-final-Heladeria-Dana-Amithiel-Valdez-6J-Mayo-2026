// lib/screens/metododepago.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MetodoPagoScreen extends StatefulWidget {
  const MetodoPagoScreen({super.key});

  @override
  State<MetodoPagoScreen> createState() => _MetodoPagoScreenState();
}

class _MetodoPagoScreenState extends State<MetodoPagoScreen> {
  String _selectedMethod = 'efectivo';
  bool _isSaving = false;
  String? _savedMethod;
  
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  final _cardHolderController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSavedPaymentMethod();
  }

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _cardHolderController.dispose();
    super.dispose();
  }

  // Cargar método de pago guardado del usuario
  Future<void> _loadSavedPaymentMethod() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      
      if (doc.exists) {
        final savedMethod = doc.get('metodo_pago') as String?;
        if (savedMethod != null) {
          setState(() {
            _savedMethod = savedMethod;
            _selectedMethod = savedMethod;
          });
        }
      }
    } catch (e) {
      print('Error al cargar método de pago: $e');
    }
  }

  // Guardar método de pago en Firestore
  Future<void> _savePaymentMethod() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showMessage('Debes iniciar sesión', Colors.red);
      return;
    }

    // Validaciones según el método seleccionado
    if (_selectedMethod == 'tarjeta') {
      if (_cardHolderController.text.trim().isEmpty) {
        _showMessage('Ingresa el nombre del titular', Colors.red);
        return;
      }
      if (_cardNumberController.text.trim().length < 15) {
        _showMessage('Número de tarjeta inválido', Colors.red);
        return;
      }
      if (_expiryController.text.trim().length < 5) {
        _showMessage('Fecha de expiración inválida (MM/AA)', Colors.red);
        return;
      }
      if (_cvvController.text.trim().length < 3) {
        _showMessage('CVV inválido', Colors.red);
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      // Guardar en Firestore
      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .update({
        'metodo_pago': _selectedMethod,
        'metodo_pago_actualizado': FieldValue.serverTimestamp(),
      });

      // Si es tarjeta, guardar datos en una subcolección
      if (_selectedMethod == 'tarjeta') {
        await FirebaseFirestore.instance
            .collection('usuarios')
            .doc(user.uid)
            .collection('tarjetas')
            .add({
          'nombre_titular': _cardHolderController.text.trim(),
          'numero_tarjeta': _maskCardNumber(_cardNumberController.text.trim()),
          'fecha_expiracion': _expiryController.text.trim(),
          'fecha_registro': FieldValue.serverTimestamp(),
        });
      }

      setState(() {
        _savedMethod = _selectedMethod;
      });

      _showMessage('✅ Método de pago guardado', Colors.green);
      
      // Limpiar campos sensibles
      _cardNumberController.clear();
      _cvvController.clear();

    } catch (e) {
      _showMessage('❌ Error al guardar: $e', Colors.red);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  // Eliminar método de pago guardado
  Future<void> _deletePaymentMethod() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar método de pago'),
        content: const Text('¿Estás seguro de que deseas eliminar tu método de pago guardado?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      setState(() => _isSaving = true);

      try {
        await FirebaseFirestore.instance
            .collection('usuarios')
            .doc(user.uid)
            .update({
          'metodo_pago': FieldValue.delete(),
        });

        setState(() {
          _savedMethod = null;
          _selectedMethod = 'efectivo';
        });

        _showMessage('🗑️ Método de pago eliminado', Colors.orange);
      } catch (e) {
        _showMessage('❌ Error al eliminar: $e', Colors.red);
      } finally {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showMessage(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _maskCardNumber(String number) {
    if (number.length < 4) return number;
    final last4 = number.substring(number.length - 4);
    return '**** **** **** $last4';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('💳 Métodos de Pago'),
        backgroundColor: Colors.pink,
        foregroundColor: Colors.white,
        actions: [
          if (_savedMethod != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _deletePaymentMethod,
              tooltip: 'Eliminar método guardado',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Método guardado actual
            if (_savedMethod != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green[200]!),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Método guardado:',
                            style: TextStyle(fontSize: 12, color: Colors.green),
                          ),
                          Text(
                            _getMethodName(_savedMethod!),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.green),
                      onPressed: () {
                        setState(() {
                          _selectedMethod = _savedMethod!;
                        });
                      },
                    ),
                  ],
                ),
              ),
            
            const SizedBox(height: 24),

            // Métodos disponibles desde Firestore
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('metodo_pago')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const SizedBox.shrink();
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final metodos = snapshot.data!.docs;
                
                if (metodos.isEmpty) {
                  return const SizedBox.shrink();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Métodos disponibles:',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    ...metodos.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return _buildPaymentCard(
                        icon: _getPaymentIcon(data['nombre'] ?? ''),
                        title: data['nombre'] ?? 'Método',
                        subtitle: data['descripcion'] ?? '',
                      );
                    }).toList(),
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),

            const Text(
              'Selecciona tu método de pago:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // Opción: Efectivo
            _buildRadioOption(
              value: 'efectivo',
              icon: Icons.account_balance_wallet,
              title: 'Efectivo',
              subtitle: 'Pago contra entrega',
              color: Colors.green,
            ),

            // Opción: Tarjeta
            _buildRadioOption(
              value: 'tarjeta',
              icon: Icons.credit_card,
              title: 'Tarjeta de crédito/débito',
              subtitle: 'Visa, Mastercard, American Express',
              color: Colors.blue,
            ),

            // Opción: QR
            _buildRadioOption(
              value: 'qr',
              icon: Icons.qr_code,
              title: 'Código QR',
              subtitle: 'Escanea y paga con tu app',
              color: Colors.orange,
            ),

            // Opción: Transferencia
            _buildRadioOption(
              value: 'transferencia',
              icon: Icons.account_balance,
              title: 'Transferencia bancaria',
              subtitle: 'BBVA, Banamex, Santander',
              color: Colors.purple,
            ),

            // Formulario de tarjeta (solo si se selecciona tarjeta)
            if (_selectedMethod == 'tarjeta') ...[
              const SizedBox(height: 24),
              const Divider(),
              const Text(
                'Datos de la tarjeta:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _cardHolderController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del titular',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _cardNumberController,
                decoration: const InputDecoration(
                  labelText: 'Número de tarjeta',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.credit_card),
                  helperText: '16 dígitos',
                ),
                keyboardType: TextInputType.number,
                maxLength: 16,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _expiryController,
                      decoration: const InputDecoration(
                        labelText: 'MM/AA',
                        border: OutlineInputBorder(),
                        helperText: 'Mes/Año',
                      ),
                      keyboardType: TextInputType.datetime,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _cvvController,
                      decoration: const InputDecoration(
                        labelText: 'CVV',
                        border: OutlineInputBorder(),
                        helperText: '3 dígitos',
                      ),
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 3,
                    ),
                  ),
                ],
              ),
            ],

            // QR Code (solo si se selecciona QR)
            if (_selectedMethod == 'qr') ...[
              const SizedBox(height: 24),
              const Divider(),
              Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.2),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.qr_code,
                        size: 150,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Escanea el código QR con tu app bancaria',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () {
                        _showMessage('Código QR generado', Colors.blue);
                      },
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Generar QR'),
                    ),
                  ],
                ),
              ),
            ],

            // Transferencia (solo si se selecciona transferencia)
            if (_selectedMethod == 'transferencia') ...[
              const SizedBox(height: 24),
              const Divider(),
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Datos bancarios:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow('Banco:', 'BBVA México'),
                      _buildInfoRow('Cuenta:', '1234 5678 9012 3456'),
                      _buildInfoRow('CLABE:', '012 345 6789 01234567 8'),
                      _buildInfoRow('Beneficiario:', 'Heladería Artesanal'),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () {
                          _showMessage('Datos bancarios copiados', Colors.blue);
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('Copiar datos'),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 32),

            // Botón guardar
            _isSaving
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _savePaymentMethod,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      _savedMethod == _selectedMethod 
                          ? '🔄 Actualizar método de pago' 
                          : '💾 Guardar método de pago',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildRadioOption({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: RadioListTile<String>(
        value: value,
        groupValue: _selectedMethod,
        onChanged: (newValue) {
          setState(() {
            _selectedMethod = newValue!;
          });
        },
        secondary: CircleAvatar(
          backgroundColor: color.withOpacity(0.2),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        activeColor: Colors.pink,
      ),
    );
  }

  Widget _buildPaymentCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.pink.withOpacity(0.2),
          child: Icon(icon, color: Colors.pink),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
      ),
    );
  }

  IconData _getPaymentIcon(String nombre) {
    switch (nombre.toLowerCase()) {
      case 'efectivo':
        return Icons.account_balance_wallet;
      case 'tarjeta':
        return Icons.credit_card;
      case 'transferencia':
        return Icons.account_balance;
      case 'qr':
        return Icons.qr_code;
      default:
        return Icons.payment;
    }
  }

  String _getMethodName(String method) {
    switch (method) {
      case 'efectivo':
        return 'Efectivo (Pago contra entrega)';
      case 'tarjeta':
        return 'Tarjeta de crédito/débito';
      case 'qr':
        return 'Código QR';
      case 'transferencia':
        return 'Transferencia bancaria';
      default:
        return method;
    }
  }
}