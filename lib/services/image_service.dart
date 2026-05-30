// lib/services/image_service.dart
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ImageService {
  final ImagePicker _picker = ImagePicker();
  
  // Seleccionar imagen de la galería
  Future<XFile?> pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      return image;
    } catch (e) {
      print('Error al seleccionar imagen: $e');
      return null;
    }
  }
  
  // Tomar foto con la cámara
  Future<XFile?> pickImageFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      return image;
    } catch (e) {
      print('Error al tomar foto: $e');
      return null;
    }
  }
  
  // Subir imagen a Firebase Storage (recibe XFile)
  Future<String?> uploadImage(XFile image, String productId) async {
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('products')
          .child('$productId.jpg');
      
      // Convertir XFile a bytes para subir
      final bytes = await image.readAsBytes();
      await ref.putData(bytes);
      
      final url = await ref.getDownloadURL();
      return url;
    } catch (e) {
      print('Error al subir imagen: $e');
      return null;
    }
  }
  
  // Eliminar imagen de Firebase Storage
  Future<void> deleteImage(String productId) async {
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('products')
          .child('$productId.jpg');
      await ref.delete();
    } catch (e) {
      print('Error al eliminar imagen: $e');
    }
  }
}