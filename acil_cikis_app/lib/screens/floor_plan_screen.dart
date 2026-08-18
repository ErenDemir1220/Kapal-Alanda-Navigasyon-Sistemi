import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/building.dart';
import '../models/node.dart';
import '../models/floor.dart';
import '../services/pathfinding_service.dart';
import '../services/positioning_service.dart';
import '../widgets/floor_plan_painter.dart';
import '../utils/app_colors.dart';

/// Kat planı görüntüleme ve navigasyon ekranı
class FloorPlanScreen extends StatefulWidget {
  final Building building;

  const FloorPlanScreen({super.key, required this.building});

  @override
  State<FloorPlanScreen> createState() => _FloorPlanScreenState();
}

class _FloorPlanScreenState extends State<FloorPlanScreen> {
  late int _currentFloor;
  Node? _selectedNode;
  RouteResult? _routeResult;
  int _currentStepIndex = 0;
  late PathfindingService _pathfinding;
  late PositioningService _positioningService;
  ui.Image? _currentFloorImage;
  bool _useHardwareBLE = false; // BLE Donanımı Kancası
  bool _isLoadingImage = false;
  final TransformationController _transformController =
      TransformationController();
  Size? _lastCanvasSize;
  final Set<String> _hazardNodes = {}; // Tutulacak yangın/göçük düğümleri

  List<int> get _floorNumbers {
    final floors = widget.building.floors.keys.toList()..sort();
    return floors;
  }

  @override
  void initState() {
    super.initState();
    _currentFloor = _floorNumbers.first;
    _pathfinding = PathfindingService(widget.building);
    _positioningService = PositioningService(widget.building);
    _loadFloorImage();
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(FloorPlanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.building != oldWidget.building) {
      _pathfinding = PathfindingService(widget.building);
    }
  }

  Future<void> _loadFloorImage() async {
    setState(() {
      _isLoadingImage = true;
      _currentFloorImage = null;
    });

    try {
      String? assetPath;
      if (_currentFloor == 0) {
        assetPath = 'assets/images/Kat Zemin.jpg';
      } else if (_currentFloor == 1) {
        assetPath = 'assets/images/Kat 1 2 Foto.jpg';
      }

      if (assetPath != null) {
        final data = await rootBundle.load(assetPath);
        final list = Uint8List.view(data.buffer);
        final codec = await ui.instantiateImageCodec(list);
        final frame = await codec.getNextFrame();
        if (mounted) {
          setState(() {
            _currentFloorImage = frame.image;
            _isLoadingImage = false;
          });
        }
      } else {
        if (mounted) {
          setState(() => _isLoadingImage = false);
        }
      }
    } catch (e) {
      debugPrint('Error loading floor image: $e');
      if (mounted) {
        setState(() => _isLoadingImage = false);
      }
    }
  }

  void _onNodeTapped(Node node) {
    setState(() {
      if (_routeResult != null) {
        _routeResult = null;
        _currentStepIndex = 0;
      }
      _selectedNode = node;
    });
  }

  void _resetZoom() {
    _transformController.value = Matrix4.identity();
  }

  void _findRoute() {
    if (_selectedNode == null) return;

    final result = _pathfinding.findRouteToNearestExit(
      _selectedNode!.id,
      hazardNodes: _hazardNodes,
    );

    setState(() {
      _routeResult = result;
      _currentStepIndex = 0;
    });

    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Rota bulunamadı'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _generateRandomHazards() {
    setState(() {
      _hazardNodes.clear();
      _routeResult = null;
      _currentStepIndex = 0;
    });

    final random = math.Random();

    for (final floor in widget.building.floors.values) {
      final possibleHazards = floor.nodes
          .where((n) => n.type == NodeType.room || n.type == NodeType.corridor)
          .toList();

      if (possibleHazards.isNotEmpty) {
        final numHazards = random.nextInt(3) + 1; // 1 ile 3 arası engel
        possibleHazards.shuffle(random);

        for (int i = 0; i < numHazards && i < possibleHazards.length; i++) {
          final hazardNode = possibleHazards[i];
          if (_selectedNode?.id != hazardNode.id) {
            _hazardNodes.add(hazardNode.id);
          }
        }
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            '🔥 Simülasyon: Rastgele yeni yangın/göçük engelleri oluşturuldu!',
          ),
          backgroundColor: AppColors.warning,
          duration: const Duration(seconds: 2),
        ),
      );
    }

    if (_selectedNode != null) {
      _findRoute();
    }
  }

  void _clearHazards() {
    setState(() {
      _hazardNodes.clear();
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ Tüm engeller temizlendi. Güvenli alan!'),
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 2),
        ),
      );
    }

    if (_selectedNode != null) {
      _findRoute(); // Engelsiz rotayı yeniden hesapla
    }
  }

  Future<void> _simulateLocation() async {
    if (_useHardwareBLE) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'BLE Sensörü Taranıyor (Lütfen 3 saniye bekleyin)...',
          ),
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 3),
        ),
      );
    }

    final locatedNode = _useHardwareBLE
        ? await _positioningService.calculateRealLocation(_currentFloor)
        : _positioningService.simulateLocationCalculation(_currentFloor);
    if (!mounted) return;

    if (locatedNode != null) {
      setState(() {
        // Harita o kata geçsin eğer farklıysa
        if (_currentFloor != locatedNode.floor) {
          _currentFloor = locatedNode.floor;
          _loadFloorImage();
        }
      });

      _onNodeTapped(locatedNode);

      if (mounted) {
        Future.delayed(
          const Duration(milliseconds: 100),
          () => _focusOnNode(locatedNode),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '📍 Konum (BLE Trilateration ile) Bulundu: ${locatedNode.name}',
            ),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Cihaz sinyal alamıyor (Yeterli Beacon Yok)'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _clearRoute() {
    setState(() {
      _routeResult = null;
      _selectedNode = null;
      _currentStepIndex = 0;
    });
    _resetZoom();
  }

  void _focusOnNode(Node node) {
    if (_lastCanvasSize == null) return;
    final floorData = _currentFloorData;
    if (floorData == null) return;

    final td = FloorPlanPainter.calculateTransform(
      floor: floorData,
      canvasSize: _lastCanvasSize!,
      backgroundImage: _currentFloorImage,
    );

    if (td == null) return;

    final pos = td.transform(node.x, node.y);

    const double targetScale = 2.0;
    final centerX = _lastCanvasSize!.width / 2;
    final centerY = _lastCanvasSize!.height / 2;

    final dx = centerX - pos.dx * targetScale;
    final dy = centerY - pos.dy * targetScale;

    setState(() {
      _transformController.value = Matrix4.identity()
        ..translateByDouble(dx, dy, 0, 1)
        ..scaleByDouble(targetScale, targetScale, targetScale, 1);
    });
  }

  Floor? get _currentFloorData => widget.building.floors[_currentFloor];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text(
          '🏢 Demo Building',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _useHardwareBLE ? Icons.bluetooth_connected : Icons.blur_linear,
              color: _useHardwareBLE ? Colors.blueAccent : Colors.white54,
            ),
            onPressed: () {
              setState(() {
                _useHardwareBLE = !_useHardwareBLE;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _useHardwareBLE
                        ? 'Gerçek BLE Sensörü Aktif (Fiziksel Mod)'
                        : 'Sanal BLE Simülasyonu Aktif',
                  ),
                  backgroundColor: _useHardwareBLE
                      ? AppColors.success
                      : AppColors.primary,
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            tooltip: 'BLE Modunu Değiştir (Simülasyon/Fiziksel)',
          ),
          IconButton(
            icon: const Icon(Icons.my_location, color: Colors.cyanAccent),
            onPressed: _simulateLocation,
            tooltip: 'Konumu Test Et',
          ),
          IconButton(
            icon: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
            onPressed: _generateRandomHazards,
            tooltip: 'Afet Simülasyonu Başlat',
          ),
          if (_hazardNodes.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.shield, color: Colors.greenAccent),
              onPressed: _clearHazards,
              tooltip: 'Engelleri Temizle',
            ),
          if (_routeResult != null)
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.danger),
              onPressed: _clearRoute,
              tooltip: 'Rotayı Temizle',
            ),
        ],
      ),
      body: SafeArea(
        child: OrientationBuilder(
          builder: (context, orientation) {
            if (orientation == Orientation.landscape) {
              return _buildLandscapeLayout();
            } else {
              return _buildPortraitLayout();
            }
          },
        ),
      ),
    );
  }

  // ─── PORTRAIT LAYOUT ─────────────────────────────────────────
  Widget _buildPortraitLayout() {
    return Column(
      children: [
        _buildFloorSelector(),
        Expanded(
          child: Stack(
            children: [_buildFloorPlanCanvas(), _buildNextFloorFab()],
          ),
        ),
        if (_selectedNode != null && _routeResult == null)
          _buildSelectedNodeInfo(),
        if (_routeResult != null && _routeResult!.success) _buildRoutePanel(),
      ],
    );
  }

  // ─── LANDSCAPE LAYOUT ────────────────────────────────────────
  Widget _buildLandscapeLayout() {
    return Row(
      children: [
        // Sol: Canvas (geniş alan)
        Expanded(
          flex: 3,
          child: Column(
            children: [
              _buildFloorSelector(),
              Expanded(
                child: Stack(
                  children: [_buildFloorPlanCanvas(), _buildNextFloorFab()],
                ),
              ),
            ],
          ),
        ),
        // Sağ: Bilgi paneli (dar alan)
        if (_selectedNode != null ||
            (_routeResult != null && _routeResult!.success))
          SizedBox(
            width: 280,
            child: Container(
              color: AppColors.surface,
              child: Column(
                children: [
                  if (_selectedNode != null && _routeResult == null)
                    _buildSelectedNodeInfoCompact(),
                  if (_routeResult != null && _routeResult!.success)
                    Expanded(child: _buildRoutePanelCompact()),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ─── FLOOR SELECTOR ──────────────────────────────────────────
  Widget _buildFloorSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.surface,
      child: Row(
        children: _floorNumbers.map((floor) {
          final isActive = floor == _currentFloor;
          final floorData = widget.building.floors[floor];
          final floorName = floor == 0 ? 'Zemin' : '$floor. Kat';
          final hasRoute =
              _routeResult?.path.any((n) => n.floor == floor) ?? false;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                if (_currentFloor != floor) {
                  setState(() => _currentFloor = floor);
                  _loadFloorImage();
                  _resetZoom();
                }
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.primary
                      : hasRoute
                      ? AppColors.primary.withValues(alpha: 0.2)
                      : Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: hasRoute && !isActive
                      ? Border.all(color: AppColors.primary, width: 1)
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      floorName,
                      style: TextStyle(
                        color: isActive ? AppColors.background : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${floorData?.nodes.length ?? 0} nokta',
                      style: TextStyle(
                        color: isActive
                            ? AppColors.background.withValues(alpha: 0.7)
                            : Colors.white54,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── FLOOR PLAN CANVAS ───────────────────────────────────────
  Widget _buildFloorPlanCanvas() {
    if (_isLoadingImage) {
      return const Center(child: CircularProgressIndicator());
    }

    final floorData = _currentFloorData;
    if (floorData == null) {
      return const Center(
        child: Text(
          'Bu kat için veri bulunamadı',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
        _lastCanvasSize = canvasSize;
        final painter = FloorPlanPainter(
          floor: floorData,
          routePath: _routeResult?.path,
          selectedNode: _selectedNode,
          backgroundImage: _currentFloorImage,
          hazardNodes: _hazardNodes,
        );

        return Container(
          color: AppColors.canvas,
          child: InteractiveViewer(
            transformationController: _transformController,
            minScale: 0.5,
            maxScale: 5.0,
            boundaryMargin: const EdgeInsets.all(100),
            child: GestureDetector(
              onTapUp: (details) {
                // InteractiveViewer içinde olduğumuz için
                // details.localPosition zaten child'ın local space'inde
                final node = painter.findNodeAtPosition(
                  details.localPosition,
                  canvasSize,
                );
                if (node != null) _onNodeTapped(node);
              },
              child: CustomPaint(painter: painter, size: canvasSize),
            ),
          ),
        );
      },
    );
  }

  // ─── NEXT FLOOR FAB ──────────────────────────────────────────
  Widget _buildNextFloorFab() {
    if (_routeResult == null || !_routeResult!.success) {
      return const SizedBox.shrink();
    }

    int? nextFloor;
    for (int i = 0; i < _routeResult!.path.length - 1; i++) {
      final current = _routeResult!.path[i];
      final next = _routeResult!.path[i + 1];

      if (current.floor == _currentFloor && next.floor != _currentFloor) {
        nextFloor = next.floor;
        break;
      }
    }

    if (nextFloor == null) return const SizedBox.shrink();

    final isDown = nextFloor < _currentFloor;

    return Positioned(
      bottom: 24,
      right: 16,
      left: 16,
      child: ElevatedButton.icon(
        icon: Icon(isDown ? Icons.arrow_downward : Icons.arrow_upward),
        label: Text('Rota ${_floorName(nextFloor)}nda Devam Ediyor'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.danger,
          foregroundColor: AppColors.background,
          padding: const EdgeInsets.symmetric(vertical: 16),
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: () {
          setState(() {
            _currentFloor = nextFloor!;
          });
          _loadFloorImage().then((_) {
            Node? entryNode;
            for (int i = 0; i < _routeResult!.path.length; i++) {
              if (_routeResult!.path[i].floor == nextFloor) {
                entryNode = _routeResult!.path[i];
                break;
              }
            }
            if (entryNode != null) {
              Future.delayed(const Duration(milliseconds: 150), () {
                if (mounted) _focusOnNode(entryNode!);
              });
            }
          });
        },
      ),
    );
  }

  // ─── PORTRAIT: SELECTED NODE INFO ────────────────────────────
  Widget _buildSelectedNodeInfo() {
    final node = _selectedNode!;
    final color = AppColors.fromNodeType(node.type);
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: color.withValues(alpha: 0.5))),
      ),
      child: Row(
        children: [
          _buildNodeIcon(node, color),
          const SizedBox(width: 12),
          Expanded(child: _buildNodeLabel(node)),
          _buildFindRouteButton(),
        ],
      ),
    );
  }

  // ─── LANDSCAPE: SELECTED NODE INFO (COMPACT) ────────────────
  Widget _buildSelectedNodeInfoCompact() {
    final node = _selectedNode!;
    final color = AppColors.fromNodeType(node.type);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: color.withValues(alpha: 0.3))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _buildNodeIcon(node, color),
              const SizedBox(width: 10),
              Expanded(child: _buildNodeLabel(node)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: _buildFindRouteButton()),
        ],
      ),
    );
  }

  // ─── PORTRAIT: ROUTE PANEL ───────────────────────────────────
  Widget _buildRoutePanel() {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Container(
      constraints: const BoxConstraints(maxHeight: 280),
      margin: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildRouteHeader(),
            Expanded(child: _buildStepList()),
          ],
        ),
      ),
    );
  }

  // ─── LANDSCAPE: ROUTE PANEL (COMPACT) ────────────────────────
  Widget _buildRoutePanelCompact() {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
        ),
      ),
      child: Column(
        children: [
          _buildRouteHeader(),
          Expanded(child: _buildStepList()),
        ],
      ),
    );
  }

  // ─── ORTAK WIDGET'LAR ────────────────────────────────────────

  Widget _buildNodeIcon(Node node, Color color) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color),
      ),
      child: Center(
        child: Text(node.type.icon, style: const TextStyle(fontSize: 18)),
      ),
    );
  }

  Widget _buildNodeLabel(Node node) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          node.name,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        Text(
          '${node.type.displayName} • ${_floorName(node.floor)}',
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildFindRouteButton() {
    return ElevatedButton.icon(
      onPressed: _findRoute,
      icon: const Icon(Icons.directions_run, size: 18),
      label: const Text('Buradan Çık!'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.danger,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildRouteHeader() {
    final steps = _routeResult!.steps;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: AppColors.primary.withValues(alpha: 0.1),
      child: Row(
        children: [
          const Icon(Icons.route, color: AppColors.primary, size: 18),
          const SizedBox(width: 6),
          Text(
            'Rota (${_routeResult!.totalDistance.toStringAsFixed(0)} birim)',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const Spacer(),
          Text(
            '${steps.length} adım',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildStepList() {
    final steps = _routeResult!.steps;
    final items = <Widget>[];
    int currentStepFloor = -999;

    for (int i = 0; i < steps.length; i++) {
      final step = steps[i];
      final nodeFloor = step.node.floor;

      if (nodeFloor != currentStepFloor) {
        currentStepFloor = nodeFloor;
        // Build Floor Header
        items.add(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.white.withValues(alpha: 0.05),
            child: Row(
              children: [
                const Icon(Icons.layers, size: 16, color: Colors.white54),
                const SizedBox(width: 8),
                Text(
                  _floorName(nodeFloor),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        );
      }

      final isCurrentFloor = step.node.floor == _currentFloor;

      items.add(
        GestureDetector(
          onTap: () {
            if (_currentFloor != step.node.floor) {
              setState(() => _currentFloor = step.node.floor);
              _loadFloorImage().then((_) {
                Future.delayed(
                  const Duration(milliseconds: 150),
                  () => _focusOnNode(step.node),
                );
              });
            } else {
              _focusOnNode(step.node);
            }
            setState(() {
              _currentStepIndex = i;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: i == _currentStepIndex
                  ? AppColors.primary.withValues(alpha: 0.15)
                  : step.isFloorChange
                  ? AppColors.warning.withValues(alpha: 0.1)
                  : null,
              border: Border(
                left: BorderSide(
                  color: i == _currentStepIndex
                      ? AppColors.primary
                      : Colors.transparent,
                  width: 4,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: step.isFloorChange
                        ? AppColors.warning
                        : isCurrentFloor
                        ? AppColors.primary
                        : Colors.white24,
                  ),
                  child: Center(
                    child: step.isFloorChange
                        ? const Icon(
                            Icons.stairs,
                            size: 16,
                            color: Colors.black,
                          )
                        : Text(
                            '${i + 1}',
                            style: TextStyle(
                              color: isCurrentFloor || step.isFloorChange
                                  ? AppColors.background
                                  : Colors.white54,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    step.instruction,
                    style: TextStyle(
                      color: isCurrentFloor ? Colors.white : Colors.white54,
                      fontSize: 13,
                      fontWeight: step.isFloorChange
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView(padding: EdgeInsets.zero, children: items);
  }

  String _floorName(int floor) {
    if (floor == 0) return 'Zemin Kat';
    if (floor < 0) return '$floor. Bodrum';
    return '$floor. Kat';
  }
}
