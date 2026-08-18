import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/node.dart';
import '../models/floor.dart';
import '../utils/app_colors.dart';

/// Koordinat dönüşüm bilgilerini tutan yardımcı sınıf.
/// paint() ve findNodeAtPosition() arasında mantık tekrarını önler.
class FloorPlanTransformData {
  final double sc;
  final double offsetX;
  final double offsetY;
  final double sourceMinX;
  final double sourceMinY;
  final double dataWidth;
  final double dataHeight;
  final double nodeCorrectionScaleX;
  final double nodeCorrectionScaleY;
  final Offset nodeCorrectionOffset;
  final bool hasImage;

  const FloorPlanTransformData({
    required this.sc,
    required this.offsetX,
    required this.offsetY,
    required this.sourceMinX,
    required this.sourceMinY,
    required this.dataWidth,
    required this.dataHeight,
    required this.nodeCorrectionScaleX,
    required this.nodeCorrectionScaleY,
    required this.nodeCorrectionOffset,
    required this.hasImage,
  });

  /// Veri koordinatlarını ekran koordinatlarına dönüştürür
  Offset transform(double x, double y) {
    double correctedX = x;
    double correctedY = y;

    if (hasImage) {
      correctedX = x * nodeCorrectionScaleX + nodeCorrectionOffset.dx;
      correctedY = y * nodeCorrectionScaleY + nodeCorrectionOffset.dy;
    }

    return Offset(
      (correctedX - sourceMinX) * sc + offsetX,
      (correctedY - sourceMinY) * sc + offsetY,
    );
  }
}

/// Kat planını canvas üzerine çizen CustomPainter
class FloorPlanPainter extends CustomPainter {
  final Floor floor;
  final List<Node>? routePath;
  final Node? selectedNode;
  final ui.Image? backgroundImage;
  final Set<String> hazardNodes;

  FloorPlanPainter({
    required this.floor,
    this.routePath,
    this.selectedNode,
    this.backgroundImage,
    this.hazardNodes = const {},
  });

  /// Node sınırlarını ve dönüşüm verilerini dışarıdan da erişilebilir şekilde hesaplar.
  static FloorPlanTransformData? calculateTransform({
    required Floor floor,
    required Size canvasSize,
    ui.Image? backgroundImage,
  }) {
    if (floor.nodes.isEmpty) return null;

    double minX = double.infinity, maxX = -double.infinity;
    double minY = double.infinity, maxY = -double.infinity;
    for (final node in floor.nodes) {
      if (node.x < minX) minX = node.x;
      if (node.x > maxX) maxX = node.x;
      if (node.y < minY) minY = node.y;
      if (node.y > maxY) maxY = node.y;
    }

    double dataWidth, dataHeight;
    double sourceMinX, sourceMinY;
    double nodeCorrectionScaleX = 1.0;
    double nodeCorrectionScaleY = 1.0;
    Offset nodeCorrectionOffset = Offset.zero;

    if (backgroundImage != null) {
      final imgW = backgroundImage.width.toDouble();
      final imgH = backgroundImage.height.toDouble();
      sourceMinX = 0;
      sourceMinY = 0;
      dataWidth = imgW;
      dataHeight = imgH;

      final nodeWidth = maxX - minX;
      final nodeHeight = maxY - minY;

      if (nodeWidth > 0 && nodeHeight > 0) {
        // Node koordinatlarını resim boyutlarına orantılı eşleme
        // %5 kenar boşluğu bırak
        final marginX = imgW * 0.05;
        final marginY = imgH * 0.05;
        final targetW = imgW - 2 * marginX;
        final targetH = imgH - 2 * marginY;

        // Bağımsız X ve Y ölçekleme (resim aspect ratio'suna uyum sağlar)
        nodeCorrectionScaleX = targetW / nodeWidth;
        nodeCorrectionScaleY = targetH / nodeHeight;

        // Offset: node'ların minX,minY'sini margin kadar kaydır
        nodeCorrectionOffset = Offset(
          marginX - minX * nodeCorrectionScaleX,
          marginY - minY * nodeCorrectionScaleY,
        );
      }
    } else {
      sourceMinX = minX;
      sourceMinY = minY;
      dataWidth = maxX - minX;
      dataHeight = maxY - minY;
    }

    if (dataWidth == 0 || dataHeight == 0) return null;

    const padding = 30.0;
    final availW = canvasSize.width - padding * 2;
    final availH = canvasSize.height - padding * 2;
    final sx = (availW / dataWidth).clamp(0.0, double.infinity).toDouble();
    final sy = (availH / dataHeight).clamp(0.0, double.infinity).toDouble();
    final sc = sx < sy ? sx : sy;
    final offsetX = padding + (availW - dataWidth * sc) / 2;
    final offsetY = padding + (availH - dataHeight * sc) / 2;

    return FloorPlanTransformData(
      sc: sc,
      offsetX: offsetX,
      offsetY: offsetY,
      sourceMinX: sourceMinX,
      sourceMinY: sourceMinY,
      dataWidth: dataWidth,
      dataHeight: dataHeight,
      nodeCorrectionScaleX: nodeCorrectionScaleX,
      nodeCorrectionScaleY: nodeCorrectionScaleY,
      nodeCorrectionOffset: nodeCorrectionOffset,
      hasImage: backgroundImage != null,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final td = calculateTransform(
      floor: floor,
      canvasSize: size,
      backgroundImage: backgroundImage,
    );
    if (td == null) return;

    // Node ID → Node hızlı erişim tablosu
    final nodeMap = <String, Node>{};
    for (final node in floor.nodes) {
      nodeMap[node.id] = node;
    }

    // --- Arka Plan Resmini Çiz ---
    if (backgroundImage != null) {
      final srcRect = Rect.fromLTWH(
        0,
        0,
        backgroundImage!.width.toDouble(),
        backgroundImage!.height.toDouble(),
      );
      final dstRect = Rect.fromLTWH(
        td.offsetX,
        td.offsetY,
        td.dataWidth * td.sc,
        td.dataHeight * td.sc,
      );
      final paint = Paint()..filterQuality = FilterQuality.high;
      canvas.drawImageRect(backgroundImage!, srcRect, dstRect, paint);
    }

    // --- Bağlantıları çiz ---
    final edgePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final hazardEdgePaint = Paint()
      ..color = AppColors.danger.withValues(alpha: 0.5)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    for (final edge in floor.edges) {
      final fromNode = nodeMap[edge.from];
      final toNode = nodeMap[edge.to];
      if (fromNode != null && toNode != null) {
        final from = td.transform(fromNode.x, fromNode.y);
        final to = td.transform(toNode.x, toNode.y);

        if (hazardNodes.contains(edge.from) || hazardNodes.contains(edge.to)) {
          canvas.drawLine(from, to, hazardEdgePaint);
        } else {
          canvas.drawLine(from, to, edgePaint);
        }
      }
    }

    // --- Kat Geçişlerini Tespit Et ---
    final transitionOutIds = <String, bool>{}; // nodeId -> isGoingDown
    final transitionInIds = <String>{}; // nodeId

    if (routePath != null && routePath!.length >= 2) {
      for (int i = 0; i < routePath!.length - 1; i++) {
        final current = routePath![i];
        final next = routePath![i + 1];

        if (current.floor == floor.floorNumber &&
            next.floor != floor.floorNumber) {
          transitionOutIds[current.id] = next.floor < current.floor;
        } else if (current.floor != floor.floorNumber &&
            next.floor == floor.floorNumber) {
          transitionInIds.add(next.id);
        }
      }
    }

    // --- Rotayı çiz ---
    if (routePath != null && routePath!.length >= 2) {
      final routePaint = Paint()
        ..color = AppColors.primary
        ..strokeWidth = 4.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final arrowPaint = Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.fill;

      for (int i = 0; i < routePath!.length - 1; i++) {
        final current = routePath![i];
        final next = routePath![i + 1];
        if (current.floor == floor.floorNumber &&
            next.floor == floor.floorNumber) {
          final from = td.transform(current.x, current.y);
          final to = td.transform(next.x, next.y);
          canvas.drawLine(from, to, routePaint);

          // Ok işareti
          final mid = Offset((from.dx + to.dx) / 2, (from.dy + to.dy) / 2);
          final dx = to.dx - from.dx;
          final dy = to.dy - from.dy;
          final len = sqrt(dx * dx + dy * dy);
          if (len > 0) {
            final ndx = dx / len * 8;
            final ndy = dy / len * 8;
            final path = Path()
              ..moveTo(mid.dx + ndx * 2, mid.dy + ndy * 2)
              ..lineTo(mid.dx - ndx + ndy, mid.dy - ndy - ndx)
              ..lineTo(mid.dx - ndx - ndy, mid.dy - ndy + ndx)
              ..close();
            canvas.drawPath(path, arrowPaint);
          }
        }
      }
    }

    // --- Noktaları çiz ---
    for (final node in floor.nodes) {
      final pos = td.transform(node.x, node.y);
      final isSelected = selectedNode?.id == node.id;
      final isOnRoute = routePath?.any((n) => n.id == node.id) ?? false;
      final isHazard = hazardNodes.contains(node.id);

      double radius = 12;
      if (node.isStair || node.isExit) radius = 16;
      if (isSelected) radius = 20;

      final isTransitionOut = transitionOutIds.containsKey(node.id);
      final isTransitionIn = transitionInIds.contains(node.id);

      // Transition In (Geldiğimiz nokta) vurgusu
      if (isTransitionIn) {
        final pulsePaint = Paint()
          ..color = AppColors.success.withValues(alpha: 0.3)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(pos, radius + 14, pulsePaint);

        final borderPulsePaint = Paint()
          ..color = AppColors.success
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke;
        canvas.drawCircle(pos, radius + 14, borderPulsePaint);
      }

      // Transition Out (Gideceğimiz nokta) vurgusu
      if (isTransitionOut) {
        final pulsePaint = Paint()
          ..color = AppColors.warning.withValues(alpha: 0.4)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(pos, radius + 16, pulsePaint);

        final borderPulsePaint = Paint()
          ..color = AppColors.warning
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke;
        canvas.drawCircle(pos, radius + 16, borderPulsePaint);
      }

      // Tehlike (Yangın) Vurgusu
      if (isHazard) {
        final pulsePaint = Paint()
          ..color = AppColors.danger.withValues(alpha: 0.4)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(pos, radius + 12, pulsePaint);

        final borderPulsePaint = Paint()
          ..color = AppColors.danger
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke;
        canvas.drawCircle(pos, radius + 12, borderPulsePaint);
      }

      if (isSelected) {
        final glowPaint = Paint()
          ..color = AppColors.accent.withValues(alpha: 0.3)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(pos, radius + 10, glowPaint);
      }

      if (isOnRoute) {
        final routeGlow = Paint()
          ..color = AppColors.primary.withValues(alpha: 0.2)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(pos, radius + 6, routeGlow);
      }

      final nodeColor = isHazard
          ? AppColors.danger
          : AppColors.fromNodeType(node.type);
      final nodePaint = Paint()
        ..color = nodeColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pos, radius, nodePaint);

      final borderPaint = Paint()
        ..color = isSelected ? AppColors.accent : Colors.white
        ..strokeWidth = isSelected ? 3.0 : 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawCircle(pos, radius, borderPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: node.name,
          style: TextStyle(
            color: Colors.white,
            fontSize: isSelected ? 12 : 10,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            shadows: const [
              Shadow(color: Colors.black, blurRadius: 4),
              Shadow(color: Colors.black, blurRadius: 8),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(pos.dx - textPainter.width / 2, pos.dy + radius + 4),
      );

      // Transition İkonlarını çiz
      if (isTransitionOut) {
        final isDown = transitionOutIds[node.id]!;
        final iconData = isDown ? Icons.arrow_downward : Icons.arrow_upward;
        final color = isDown ? AppColors.danger : AppColors.primary;

        final iconPainter = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(iconData.codePoint),
            style: TextStyle(
              fontSize: 26,
              fontFamily: iconData.fontFamily,
              package: iconData.fontPackage,
              color: color,
              shadows: const [Shadow(color: Colors.white, blurRadius: 4)],
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        iconPainter.layout();
        // İkonu node'un üstüne çiz (havada)
        iconPainter.paint(
          canvas,
          Offset(
            pos.dx - iconPainter.width / 2,
            pos.dy - radius - iconPainter.height - 2,
          ),
        );
      }

      if (isTransitionIn) {
        final iconData = Icons.location_on;
        final iconPainter = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(iconData.codePoint),
            style: TextStyle(
              fontSize: 24,
              fontFamily: iconData.fontFamily,
              package: iconData.fontPackage,
              color: AppColors.success,
              shadows: const [Shadow(color: Colors.white, blurRadius: 4)],
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        iconPainter.layout();
        iconPainter.paint(
          canvas,
          Offset(
            pos.dx - iconPainter.width / 2,
            pos.dy - radius - iconPainter.height - 2,
          ),
        );
      }

      // Ateş / Yangın İkonu
      if (isHazard) {
        const iconData = Icons.local_fire_department;
        final iconPainter = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(iconData.codePoint),
            style: TextStyle(
              fontSize: radius * 1.5,
              fontFamily: iconData.fontFamily,
              package: iconData.fontPackage,
              color: Colors.white,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        iconPainter.layout();
        iconPainter.paint(
          canvas,
          Offset(
            pos.dx - iconPainter.width / 2,
            pos.dy - iconPainter.height / 2,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant FloorPlanPainter oldDelegate) {
    return floor != oldDelegate.floor ||
        routePath != oldDelegate.routePath ||
        selectedNode != oldDelegate.selectedNode ||
        backgroundImage != oldDelegate.backgroundImage ||
        hazardNodes != oldDelegate.hazardNodes;
  }

  /// Ekrandaki bir noktaya tıklandığında en yakın node'u bul
  Node? findNodeAtPosition(Offset tapPosition, Size canvasSize) {
    final td = calculateTransform(
      floor: floor,
      canvasSize: canvasSize,
      backgroundImage: backgroundImage,
    );
    if (td == null) return null;

    Node? closest;
    double closestDist = double.infinity;

    for (final node in floor.nodes) {
      final screenPos = td.transform(node.x, node.y);
      final dist = (tapPosition - screenPos).distance;
      if (dist < 30 && dist < closestDist) {
        closest = node;
        closestDist = dist;
      }
    }

    return closest;
  }
}
