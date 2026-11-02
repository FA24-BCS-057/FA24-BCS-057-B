import 'dart:math';
import 'package:flutter/material.dart';

import '../models/studio_entities.dart';

class SheetMarkupLayer057 extends StatefulWidget {
  final int sheetNumber;
  final Size sheetSize;
  final List<MarkupStroke057> strokes;
  final MarkupKind057? selectedKind;
  final bool eraserMode;
  final int selectedArgb;
  final ValueChanged<MarkupStroke057> onAddStroke;
  final ValueChanged<String> onEraseStroke;
  final ValueChanged<MarkupStroke057> onOpenComment;

  const SheetMarkupLayer057({
    super.key,
    required this.sheetNumber,
    required this.sheetSize,
    required this.strokes,
    required this.selectedKind,
    required this.eraserMode,
    required this.selectedArgb,
    required this.onAddStroke,
    required this.onEraseStroke,
    required this.onOpenComment,
  });

  @override
  State<SheetMarkupLayer057> createState() => _SheetMarkupLayer057State();
}

class _SheetMarkupLayer057State extends State<SheetMarkupLayer057> {
  Offset? _origin;
  Offset? _cursor;
  final List<Offset> _liveInk = [];

  Offset _toUnit(Offset p) => Offset(
        (p.dx / max(1.0, widget.sheetSize.width)).clamp(0.0, 1.0),
        (p.dy / max(1.0, widget.sheetSize.height)).clamp(0.0, 1.0),
      );

  void _eraseNear(Offset local) {
    final u = _toUnit(local);
    for (final s in widget.strokes.reversed) {
      if (s.unitBounds != null && s.unitBounds!.inflate(0.03).contains(u)) {
        widget.onEraseStroke(s.strokeId);
        return;
      }
      for (final pt in s.unitPoints) {
        if ((pt - u).distance < 0.045) {
          widget.onEraseStroke(s.strokeId);
          return;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.selectedKind != null || widget.eraserMode;

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !active,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) {
                if (widget.eraserMode) {
                  _eraseNear(d.localPosition);
                  return;
                }
                final k = widget.selectedKind;
                if (k == null) return;
                final u = _toUnit(d.localPosition);
                if (k == MarkupKind057.commentPin) {
                  widget.onAddStroke(
                    MarkupStroke057(
                      strokeId: 'mk_${DateTime.now().microsecondsSinceEpoch}',
                      docUid: '',
                      sheetNumber: widget.sheetNumber,
                      kind: MarkupKind057.commentPin,
                      argbColor: widget.selectedArgb,
                      noteBody: 'Editorial margin note',
                      unitBounds: Rect.fromLTWH(
                        (u.dx - 0.025).clamp(0.02, 0.92),
                        (u.dy - 0.025).clamp(0.02, 0.92),
                        0.05,
                        0.05,
                      ),
                      createdAt: DateTime.now(),
                    ),
                  );
                } else if (k != MarkupKind057.inkPen) {
                  widget.onAddStroke(
                    MarkupStroke057(
                      strokeId: 'mk_${DateTime.now().microsecondsSinceEpoch}',
                      docUid: '',
                      sheetNumber: widget.sheetNumber,
                      kind: k,
                      argbColor: widget.selectedArgb,
                      unitBounds: Rect.fromLTWH(
                        (u.dx - 0.22).clamp(0.04, 0.52),
                        (u.dy - 0.015).clamp(0.02, 0.95),
                        0.44,
                        0.032,
                      ),
                      createdAt: DateTime.now(),
                    ),
                  );
                }
              },
              onPanStart: (d) {
                if (widget.eraserMode) {
                  _eraseNear(d.localPosition);
                  return;
                }
                if (widget.selectedKind == null) return;
                setState(() {
                  _origin = d.localPosition;
                  _cursor = d.localPosition;
                  _liveInk
                    ..clear()
                    ..add(_toUnit(d.localPosition));
                });
              },
              onPanUpdate: (d) {
                if (widget.eraserMode) {
                  _eraseNear(d.localPosition);
                  return;
                }
                if (widget.selectedKind == null) return;
                setState(() {
                  _cursor = d.localPosition;
                  if (widget.selectedKind == MarkupKind057.inkPen) {
                    _liveInk.add(_toUnit(d.localPosition));
                  }
                });
              },
              onPanEnd: (_) {
                final k = widget.selectedKind;
                if (k == null || widget.eraserMode) return;
                if (k == MarkupKind057.inkPen && _liveInk.length >= 2) {
                  widget.onAddStroke(
                    MarkupStroke057(
                      strokeId: 'mk_${DateTime.now().microsecondsSinceEpoch}',
                      docUid: '',
                      sheetNumber: widget.sheetNumber,
                      kind: MarkupKind057.inkPen,
                      argbColor: widget.selectedArgb,
                      unitPoints: List<Offset>.from(_liveInk),
                      createdAt: DateTime.now(),
                    ),
                  );
                } else if (_origin != null &&
                    _cursor != null &&
                    k != MarkupKind057.commentPin &&
                    k != MarkupKind057.inkPen) {
                  final r = Rect.fromPoints(_toUnit(_origin!), _toUnit(_cursor!));
                  if (r.width > 0.03) {
                    widget.onAddStroke(
                      MarkupStroke057(
                        strokeId: 'mk_${DateTime.now().microsecondsSinceEpoch}',
                        docUid: '',
                        sheetNumber: widget.sheetNumber,
                        kind: k,
                        argbColor: widget.selectedArgb,
                        unitBounds: Rect.fromLTWH(
                          r.left,
                          r.top,
                          r.width,
                          max(r.height, 0.028),
                        ),
                        createdAt: DateTime.now(),
                      ),
                    );
                  }
                }
                setState(() {
                  _origin = null;
                  _cursor = null;
                  _liveInk.clear();
                });
              },
              child: CustomPaint(
                painter: _SheetMarkupPainter057(
                  strokes: widget.strokes,
                  liveInk: _liveInk,
                  dragPreview: (_origin != null &&
                          _cursor != null &&
                          widget.selectedKind != MarkupKind057.inkPen)
                      ? Rect.fromPoints(_origin!, _cursor!)
                      : null,
                  activeCol: Color(widget.selectedArgb),
                ),
              ),
            ),
          ),
        ),
        for (final pin in widget.strokes.where(
          (s) => s.kind == MarkupKind057.commentPin && s.unitBounds != null,
        ))
          Positioned(
            left: pin.unitBounds!.left * widget.sheetSize.width,
            top: pin.unitBounds!.top * widget.sheetSize.height,
            child: GestureDetector(
              onTap: () {
                if (widget.eraserMode) {
                  widget.onEraseStroke(pin.strokeId);
                } else {
                  widget.onOpenComment(pin);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Color(pin.argbColor),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.mode_comment_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SheetMarkupPainter057 extends CustomPainter {
  final List<MarkupStroke057> strokes;
  final List<Offset> liveInk;
  final Rect? dragPreview;
  final Color activeCol;

  const _SheetMarkupPainter057({
    required this.strokes,
    required this.liveInk,
    required this.dragPreview,
    required this.activeCol,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      final c = Color(s.argbColor);
      switch (s.kind) {
        case MarkupKind057.highlight:
          if (s.unitBounds != null) {
            final r = _scale(s.unitBounds!, size);
            canvas.drawRRect(
              RRect.fromRectAndRadius(r, const Radius.circular(4)),
              Paint()..color = c.withOpacity(0.35),
            );
          }
          break;
        case MarkupKind057.underline:
          if (s.unitBounds != null) {
            final r = _scale(s.unitBounds!, size);
            canvas.drawLine(
              Offset(r.left, r.bottom),
              Offset(r.right, r.bottom),
              Paint()
                ..color = c
                ..strokeWidth = 2.5,
            );
          }
          break;
        case MarkupKind057.strikethrough:
          if (s.unitBounds != null) {
            final r = _scale(s.unitBounds!, size);
            canvas.drawLine(
              Offset(r.left, r.center.dy),
              Offset(r.right, r.center.dy),
              Paint()
                ..color = c
                ..strokeWidth = 2.4,
            );
          }
          break;
        case MarkupKind057.inkPen:
          if (s.unitPoints.length >= 2) {
            final path = Path()
              ..moveTo(
                s.unitPoints.first.dx * size.width,
                s.unitPoints.first.dy * size.height,
              );
            for (var i = 1; i < s.unitPoints.length; i++) {
              path.lineTo(
                s.unitPoints[i].dx * size.width,
                s.unitPoints[i].dy * size.height,
              );
            }
            canvas.drawPath(
              path,
              Paint()
                ..color = c
                ..style = PaintingStyle.stroke
                ..strokeCap = StrokeCap.round
                ..strokeWidth = 2.6,
            );
          }
          break;
        case MarkupKind057.commentPin:
          break;
      }
    }

    if (liveInk.length >= 2) {
      final path = Path()
        ..moveTo(liveInk.first.dx * size.width, liveInk.first.dy * size.height);
      for (var i = 1; i < liveInk.length; i++) {
        path.lineTo(liveInk[i].dx * size.width, liveInk[i].dy * size.height);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = activeCol
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2.6,
      );
    }

    if (dragPreview != null) {
      canvas.drawRect(
        dragPreview!,
        Paint()..color = activeCol.withOpacity(0.26),
      );
    }
  }

  Rect _scale(Rect u, Size s) => Rect.fromLTWH(
        u.left * s.width,
        u.top * s.height,
        u.width * s.width,
        u.height * s.height,
      );

  @override
  bool shouldRepaint(covariant _SheetMarkupPainter057 oldDelegate) => true;
}
