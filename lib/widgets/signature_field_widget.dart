import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:signature/signature.dart';

/// Widget reutilizable para campos de tipo 'signature'.
/// Proporciona un lienzo para firma digital con opciones de limpiar y guardar.
class SignatureFieldWidget extends StatefulWidget {
  final String fieldName;
  final String label;
  final bool isRequired;
  final ValueChanged<String?> onChanged; // Retorna la ruta del archivo PNG

  const SignatureFieldWidget({
    super.key,
    required this.fieldName,
    required this.label,
    required this.isRequired,
    required this.onChanged,
  });

  @override
  State<SignatureFieldWidget> createState() => _SignatureFieldWidgetState();
}

class _SignatureFieldWidgetState extends State<SignatureFieldWidget> {
  late final SignatureController _controller;
  bool _isSigned = false;
  bool _isSaving = false;
  String? _savedPath;

  @override
  void initState() {
    super.initState();
    _controller = SignatureController(
      penStrokeWidth: 2.5,
      penColor: const Color(0xFF00B4D8),
      exportBackgroundColor: const Color(0xFF0D1B2A),
      exportPenColor: Colors.white,
      onDrawEnd: _onDrawEnd,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDrawEnd() {
    if (_controller.isNotEmpty && !_isSigned) {
      setState(() => _isSigned = true);
    }
  }

  void _clear() {
    _controller.clear();
    setState(() {
      _isSigned = false;
      _savedPath = null;
    });
    widget.onChanged(null);
  }

  Future<void> _saveSignature() async {
    if (_controller.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      final ui.Image? image = await _controller.toImage();
      if (image == null) return;

      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final bytes = byteData.buffer.asUint8List();

      // Guardar en directorio temporal
      final tempDir = await getTemporaryDirectory();
      final fileName = 'signature_${widget.fieldName}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(bytes);

      setState(() {
        _savedPath = file.path;
        _isSaving = false;
      });

      widget.onChanged(file.path);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text('Firma guardada correctamente'),
              ],
            ),
            backgroundColor: const Color(0xFF4CAF50),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar la firma: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label
        Row(
          children: [
            Text(
              widget.label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (widget.isRequired)
              const Text(' *', style: TextStyle(color: Color(0xFFFF6B6B), fontSize: 14)),
          ],
        ),
        const SizedBox(height: 10),

        // Lienzo de firma
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _isSigned
                  ? const Color(0xFF00B4D8).withValues(alpha: 0.6)
                  : Colors.white.withValues(alpha: 0.12),
              width: 1.5,
            ),
            color: const Color(0xFF0D1B2A),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Stack(
              children: [
                Signature(
                  controller: _controller,
                  height: 160,
                  backgroundColor: Colors.transparent,
                ),
                // Hint text cuando el lienzo está vacío
                if (!_isSigned)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.draw_rounded,
                              color: Colors.white.withValues(alpha: 0.15),
                              size: 32,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Firme aquí',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.2),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Botones de acción
        Row(
          children: [
            // Botón limpiar
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isSigned ? _clear : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFFF6B6B),
                  side: BorderSide(
                    color: _isSigned
                        ? const Color(0xFFFF6B6B).withValues(alpha: 0.5)
                        : Colors.white12,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                icon: const Icon(Icons.clear_rounded, size: 16),
                label: const Text('Limpiar', style: TextStyle(fontSize: 13)),
              ),
            ),
            const SizedBox(width: 10),
            // Botón guardar firma
            Expanded(
              child: ElevatedButton.icon(
                onPressed: (_isSigned && !_isSaving) ? _saveSignature : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00B4D8),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.white10,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                icon: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Icon(
                        _savedPath != null ? Icons.check_rounded : Icons.save_rounded,
                        size: 16,
                      ),
                label: Text(
                  _savedPath != null ? 'Guardada ✓' : 'Guardar Firma',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
