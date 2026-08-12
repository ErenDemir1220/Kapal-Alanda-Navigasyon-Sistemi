import 'package:flutter/material.dart';
import '../models/node.dart';

/// Uygulama genelinde kullanılan renk sabitleri
class AppColors {
  AppColors._(); // Instance oluşturulamaz

  // Ana renkler
  static const Color primary = Color(0xFF00D4FF);
  static const Color secondary = Color(0xFF00FF88);
  static const Color accent = Color(0xFFFFD700);

  // Arka plan renkleri
  static const Color background = Color(0xFF1A1A2E);
  static const Color surface = Color(0xFF16213E);
  static const Color canvas = Color(0xFF0D1117);

  // Node tipleri
  static const Color nodeRoom = Color(0xFF764BA2);
  static const Color nodeCorridor = Color(0xFFF5576C);
  static const Color nodeStair = Color(0xFF00F2FE);
  static const Color nodeExit = Color(0xFF43E97B);

  // Durumsal
  static const Color danger = Colors.redAccent;
  static const Color success = Color(0xFF43E97B);
  static const Color warning = Color(0xFFFFB74D);

  /// NodeType'a göre renk döndür
  static Color fromNodeType(NodeType type) {
    switch (type) {
      case NodeType.room:
        return nodeRoom;
      case NodeType.corridor:
        return nodeCorridor;
      case NodeType.stair:
        return nodeStair;
      case NodeType.exit:
        return nodeExit;
    }
  }
}
