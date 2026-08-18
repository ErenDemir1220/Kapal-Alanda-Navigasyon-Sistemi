// ignore_for_file: avoid_print

import 'dart:io';
import 'package:flutter/widgets.dart';

void main() async {
  final assetDirectory = Directory.current.uri.resolve('assets/images/');
  final files = [
    File.fromUri(assetDirectory.resolve('Kat Zemin.jpg')),
    File.fromUri(assetDirectory.resolve('Kat 1 2 Foto.jpg')),
  ];

  for (final file in files) {
    final path = file.path;
    try {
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
