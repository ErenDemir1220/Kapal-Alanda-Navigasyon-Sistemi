import 'dart:io';
import 'package:flutter/widgets.dart';

void main() async {
  final files = [
    'c:\\Users\\erend\\Tubitak Projesi\\acil_cikis_app\\assets\\images\\Kat Zemin.jpg',
    'c:\\Users\\erend\\Tubitak Projesi\\acil_cikis_app\\assets\\images\\Kat 1 2 Foto.jpg',
  ];

  for (final path in files) {
    try {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final image = await decodeImageFromList(bytes);
        print('Image: $path');
        print('Size: ${image.width} x ${image.height}');
      } else {
        print('File not found: $path');
      }
    } catch (e) {
      print('Error: $e');
    }
  }
}
