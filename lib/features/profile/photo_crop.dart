// "Move and scale" before upload: pinch or slide to zoom, drag to place,
// rotate in quarter turns. The ring is only a guide; the file stays square so
// the desk's views can frame it their own way.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const Key photoCropRotateKey = Key('photo-crop-rotate');
const Key photoCropUseKey = Key('photo-crop-use');
const Key photoCropZoomKey = Key('photo-crop-zoom');

const double _maxZoom = 4;

/// A decoded, upright photo: JPEG bytes plus their pixel size.
typedef CropSource = ({Uint8List bytes, int width, int height});

/// The square of the photo that is inside the frame, in pixels.
typedef CropArea = ({int x, int y, int size});

/// Bakes the camera's orientation in so what is shown is what gets cut.
CropSource? prepareForCrop(Uint8List bytes) {
  img.Image? image;
  try {
    image = img.decodeImage(bytes);
  } catch (_) {
    return null;
  }
  if (image == null) {
    return null;
  }
  return _source(img.bakeOrientation(image));
}

CropSource rotateQuarter(CropSource source) =>
    _source(img.copyRotate(img.decodeJpg(source.bytes)!, angle: 90));

CropSource _source(img.Image image) => (
  bytes: img.encodeJpg(image, quality: 95),
  width: image.width,
  height: image.height,
);

/// [topLeft] and [zoom] describe the viewer: at zoom 1 the photo's short side
/// fills the [viewport]-wide frame, and [topLeft] is in those display units.
CropArea cropAreaFor({
  required int width,
  required int height,
  required double viewport,
  required Offset topLeft,
  required double zoom,
}) {
  final int shortSide = math.min(width, height);
  final double perUnit = shortSide / viewport;
  final int size = (viewport / zoom * perUnit).round().clamp(1, shortSide);
  return (
    x: (topLeft.dx * perUnit).round().clamp(0, width - size),
    y: (topLeft.dy * perUnit).round().clamp(0, height - size),
    size: size,
  );
}

Uint8List cutSquare(({Uint8List bytes, CropArea area}) request) {
  final img.Image cut = img.copyCrop(
    img.decodeJpg(request.bytes)!,
    x: request.area.x,
    y: request.area.y,
    width: request.area.size,
    height: request.area.size,
  );
  return img.encodeJpg(cut, quality: 95);
}

/// Returns the cut photo, or null when the member backs out.
typedef PhotoCropper =
    Future<Uint8List?> Function(BuildContext context, Uint8List picked);

final photoCropperProvider = Provider<PhotoCropper>(
  (ref) =>
      (BuildContext context, Uint8List picked) =>
          Navigator.of(context, rootNavigator: true).push<Uint8List>(
            MaterialPageRoute<Uint8List>(
              fullscreenDialog: true,
              builder: (_) => PhotoCropScreen(picked: picked),
            ),
          ),
);

class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({required this.picked, super.key});

  final Uint8List picked;

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  final TransformationController _view = TransformationController();

  CropSource? _source;

  /// Preparing, rotating or cutting.
  bool _busy = true;

  /// The frame's side from the last layout.
  double _side = 0;

  /// The source the view was last centred for.
  CropSource? _centred;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    final CropSource? source = await compute(prepareForCrop, widget.picked);
    if (!mounted) {
      return;
    }
    if (source == null) {
      // The upload step reports "not a photo" for these bytes.
      Navigator.of(context).pop(widget.picked);
      return;
    }
    setState(() {
      _source = source;
      _busy = false;
    });
  }

  Future<void> _rotate() async {
    setState(() => _busy = true);
    final CropSource turned = await compute(rotateQuarter, _source!);
    if (mounted) {
      setState(() {
        _source = turned;
        _busy = false;
      });
    }
  }

  Future<void> _use() async {
    final CropSource source = _source!;
    final CropArea area = cropAreaFor(
      width: source.width,
      height: source.height,
      viewport: _side,
      topLeft: _view.toScene(Offset.zero),
      zoom: _zoom,
    );
    setState(() => _busy = true);
    final Uint8List cut = await compute(cutSquare, (
      bytes: source.bytes,
      area: area,
    ));
    if (mounted) {
      Navigator.of(context).pop(cut);
    }
  }

  double get _zoom => _view.value.storage[0];

  Size _display(CropSource source, double side) {
    final double scale = side / math.min(source.width, source.height);
    return Size(source.width * scale, source.height * scale);
  }

  /// Places [scene] (a point on the photo) in the middle of the frame at
  /// [zoom], without letting an edge of the photo come inside the frame.
  void _show(Offset scene, double zoom) {
    final Size size = _display(_source!, _side);
    final double dx = (_side / 2 - scene.dx * zoom).clamp(
      _side - size.width * zoom,
      0,
    );
    final double dy = (_side / 2 - scene.dy * zoom).clamp(
      _side - size.height * zoom,
      0,
    );
    _view.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(zoom, zoom, zoom, 1);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CropSource? source = _source;
    return Theme(
      data: ThemeData.dark(useMaterial3: true),
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          leading: const CloseButton(),
          title: Text(l10n.profilePhotoAdjust),
        ),
        body: SafeArea(
          child: source == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: <Widget>[
                    Expanded(
                      child: LayoutBuilder(
                        builder: (_, BoxConstraints box) => Center(
                          child: _frame(
                            source,
                            math.min(box.maxWidth, box.maxHeight),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(Brand.spaceLg),
                      child: _controls(l10n),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _frame(CropSource source, double side) {
    final Size size = _display(source, side);
    if (!identical(_centred, source) || _side != side) {
      _centred = source;
      _side = side;
      // After the frame: the controller has listeners that rebuild.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _show(size.center(Offset.zero), 1);
        }
      });
    }
    return SizedBox.square(
      dimension: side,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          InteractiveViewer(
            transformationController: _view,
            constrained: false,
            minScale: 1,
            maxScale: _maxZoom,
            child: Image.memory(
              source.bytes,
              width: size.width,
              height: size.height,
              fit: BoxFit.fill,
              gaplessPlayback: true,
            ),
          ),
          const IgnorePointer(child: CustomPaint(painter: _RingPainter())),
          if (_busy) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  Widget _controls(AppLocalizations l10n) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Icon(Icons.image_outlined, size: 18),
            Expanded(
              child: ValueListenableBuilder<Matrix4>(
                valueListenable: _view,
                builder: (_, _, _) => Slider(
                  key: photoCropZoomKey,
                  min: 1,
                  max: _maxZoom,
                  value: _zoom.clamp(1, _maxZoom),
                  semanticFormatterCallback: (double v) =>
                      '${l10n.profilePhotoZoom} ${v.toStringAsFixed(1)}',
                  onChanged: _busy
                      ? null
                      : (double v) => _show(
                          _view.toScene(Offset(_side / 2, _side / 2)),
                          v,
                        ),
                ),
              ),
            ),
            const Icon(Icons.image_outlined, size: 28),
            IconButton(
              key: photoCropRotateKey,
              tooltip: l10n.profilePhotoRotate,
              onPressed: _busy ? null : _rotate,
              icon: const Icon(Icons.rotate_90_degrees_cw_outlined),
            ),
          ],
        ),
        const SizedBox(height: Brand.spaceLg),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: photoCropUseKey,
            onPressed: _busy ? null : _use,
            child: Text(l10n.profilePhotoUse),
          ),
        ),
      ],
    );
  }
}

/// Dims everything outside the circle the avatar will show.
class _RingPainter extends CustomPainter {
  const _RingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Rect frame = Offset.zero & size;
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(frame)
          ..addOval(frame),
        Paint()..color = Colors.black.withValues(alpha: 0.6),
      )
      ..drawOval(
        frame.deflate(0.75),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white70,
      );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => false;
}
