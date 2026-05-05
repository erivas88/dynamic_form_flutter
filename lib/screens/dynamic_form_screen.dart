import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/custom_form.dart';
import '../models/form_field_model.dart';
import '../services/form_service.dart';
import '../widgets/photo_field_widget.dart';
import '../widgets/signature_field_widget.dart';

/// Pantalla principal del generador de formularios dinámicos.
/// Carga el esquema de la API y construye cada campo dinámicamente.
class DynamicFormScreen extends StatefulWidget {
  const DynamicFormScreen({super.key});

  @override
  State<DynamicFormScreen> createState() => _DynamicFormScreenState();
}

class _DynamicFormScreenState extends State<DynamicFormScreen>
    with SingleTickerProviderStateMixin {
  // ── Estado ──────────────────────────────────────────────────────────────────
  final FormService _formService = FormService();
  final _formKey = GlobalKey<FormState>();

  CustomForm? _form;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  /// Almacena todas las respuestas del formulario.
  /// Key = field.name  |  Value = respuesta dinámica (String, File path, etc.)
  final Map<String, dynamic> _formValues = {};

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  // ── Ciclo de vida ───────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _loadForm();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  // ── Lógica de API ───────────────────────────────────────────────────────────
  Future<void> _loadForm() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final form = await _formService.fetchForm();
      if (mounted) {
        setState(() {
          _form = form;
          _isLoading = false;
        });
        _fadeController.forward(from: 0);
      }
    } on FormServiceException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _isLoading = false;
        });
      }
    }
  }

  // ── Acción de envío ─────────────────────────────────────────────────────────
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    // Verificar campos de archivo requeridos
    for (final field in _form!.fields) {
      if (field.required &&
          (field.type == 'photo' || field.type == 'signature') &&
          _formValues[field.name] == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('El campo "${field.label}" es requerido.'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    // Preparar payload JSON para consola (simula MultipartRequest)
    final payload = <String, dynamic>{};
    for (final entry in _formValues.entries) {
      if (entry.value != null) payload[entry.key] = entry.value;
    }

    // Imprimir en consola como JSON formateado
    debugPrint('');
    debugPrint('══════════════════════════════════════════');
    debugPrint('  PAYLOAD PREPARADO PARA MultipartRequest');
    debugPrint('══════════════════════════════════════════');
    debugPrint(const JsonEncoder.withIndent('  ').convert(payload));
    debugPrint('══════════════════════════════════════════');
    debugPrint('');

    await Future.delayed(const Duration(milliseconds: 800)); // Simular latencia

    if (mounted) {
      setState(() => _isSubmitting = false);
      _showSuccessDialog(payload);
    }
  }

  void _showSuccessDialog(Map<String, dynamic> payload) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF1A2940),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF4CAF50),
                  size: 48,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '¡Formulario Listo!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Los datos han sido recolectados (${payload.length} campos).\nRevisa la consola para ver el JSON.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
              const SizedBox(height: 20),
              // Preview del payload
              Container(
                constraints: const BoxConstraints(maxHeight: 200),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    const JsonEncoder.withIndent('  ').convert(payload),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      color: Color(0xFF00B4D8),
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00B4D8),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Cerrar', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Constructor de Widgets ──────────────────────────────────────────────────
  /// El renderer principal. Usa un switch sobre field.type para retornar
  /// el widget adecuado. Agregar un nuevo tipo es tan simple como añadir
  /// un nuevo `case` aquí.
  Widget _buildWidget(FormFieldModel field) {
    switch (field.type) {
      case 'text':
        return _buildTextField(field);

      case 'select':
        return _buildDropdownField(field);

      case 'photo':
        return PhotoFieldWidget(
          fieldName: field.name,
          label: field.label,
          isRequired: field.required,
          onChanged: (path) => _formValues[field.name] = path,
        );

      case 'signature':
        return SignatureFieldWidget(
          fieldName: field.name,
          label: field.label,
          isRequired: field.required,
          onChanged: (path) => _formValues[field.name] = path,
        );

      // ── Extensión futura: agregar nuevos tipos aquí ──
      // case 'location':
      //   return LocationFieldWidget(...);
      // case 'date':
      //   return DatePickerFieldWidget(...);

      default:
        return _buildTextField(field); // Fallback seguro para tipos desconocidos
    }
  }

  Widget _buildTextField(FormFieldModel field) {
    return TextFormField(
      style: const TextStyle(color: Colors.white, fontSize: 15),
      cursorColor: const Color(0xFF00B4D8),
      decoration: _inputDecoration(
        label: field.label,
        hint: field.placeholder ?? 'Ingrese ${field.label.toLowerCase()}',
        isRequired: field.required,
        icon: Icons.text_fields_rounded,
      ),
      validator: field.required
          ? (v) => (v == null || v.trim().isEmpty) ? 'Este campo es requerido' : null
          : null,
      onSaved: (v) => _formValues[field.name] = v?.trim(),
    );
  }

  Widget _buildDropdownField(FormFieldModel field) {
    return DropdownButtonFormField<String>(
      value: _formValues[field.name] as String?,
      dropdownColor: const Color(0xFF1E2A3A),
      style: const TextStyle(color: Colors.white, fontSize: 15),
      iconEnabledColor: const Color(0xFF00B4D8),
      decoration: _inputDecoration(
        label: field.label,
        hint: 'Selecciona una opción',
        isRequired: field.required,
        icon: Icons.arrow_drop_down_circle_rounded,
      ),
      items: field.options
          .map((opt) => DropdownMenuItem(
                value: opt,
                child: Text(opt, style: const TextStyle(color: Colors.white)),
              ))
          .toList(),
      validator: field.required
          ? (v) => v == null ? 'Selecciona una opción' : null
          : null,
      onChanged: (v) => setState(() => _formValues[field.name] = v),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required bool isRequired,
    required IconData icon,
  }) {
    final labelText = isRequired ? '$label *' : label;
    return InputDecoration(
      labelText: labelText,
      hintText: hint,
      labelStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.55),
        fontSize: 13,
      ),
      hintStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.25),
        fontSize: 13,
      ),
      prefixIcon: Icon(icon, color: const Color(0xFF00B4D8), size: 20),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.04),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF00B4D8), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFFF6B6B)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 1.5),
      ),
      errorStyle: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 11),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      pinned: true,
      stretch: true,
      backgroundColor: const Color(0xFF0A1628),
      surfaceTintColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground],
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0D1B2A), Color(0xFF1A2940), Color(0xFF0D1B2A)],
            ),
          ),
          child: Stack(
            children: [
              // Decoración de fondo
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF00B4D8).withValues(alpha: 0.06),
                  ),
                ),
              ),
              Positioned(
                left: -20,
                bottom: -20,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF7B2FBE).withValues(alpha: 0.06),
                  ),
                ),
              ),
              // Contenido del header
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00B4D8).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.dynamic_form_rounded,
                              color: Color(0xFF00B4D8),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _form?.title ?? 'Formulario Dinámico',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: -0.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _form != null
                                      ? '${_form!.fields.length} campos • Server-Driven UI'
                                      : 'Cargando esquema...',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.45),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Botón recargar
                          if (!_isLoading)
                            IconButton(
                              onPressed: _loadForm,
                              icon: const Icon(
                                Icons.refresh_rounded,
                                color: Color(0xFF00B4D8),
                              ),
                              tooltip: 'Recargar formulario',
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return _buildLoadingState();
    if (_errorMessage != null) return _buildErrorState();
    if (_form == null || _form!.fields.isEmpty) return _buildEmptyState();
    return _buildForm();
  }

  Widget _buildLoadingState() {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.6,
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: Color(0xFF00B4D8),
              strokeWidth: 2.5,
            ),
            SizedBox(height: 20),
            Text(
              'Cargando formulario...',
              style: TextStyle(color: Colors.white54, fontSize: 14),
            ),
            SizedBox(height: 6),
            Text(
              'Conectando con el servidor',
              style: TextStyle(color: Colors.white24, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.6,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF6B6B).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: Color(0xFFFF6B6B),
                  size: 48,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Error de conexión',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white38, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: _loadForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00B4D8),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Text(
        'El formulario no tiene campos.',
        style: TextStyle(color: Colors.white38),
      ),
    );
  }

  Widget _buildForm() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Descripción del formulario
              if (_form!.description != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00B4D8).withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF00B4D8).withValues(alpha: 0.15),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: const Color(0xFF00B4D8).withValues(alpha: 0.7),
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _form!.description!,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Campos del formulario — generados dinámicamente
              ..._form!.fields.asMap().entries.map((entry) {
                final index = entry.key;
                final field = entry.value;
                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 300 + (index * 60)),
                  curve: Curves.easeOut,
                  builder: (_, value, child) => Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, 20 * (1 - value)),
                      child: child,
                    ),
                  ),
                  child: _buildFieldCard(field),
                );
              }),

              const SizedBox(height: 10),

              // Botón Enviar
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldCard(FormFieldModel field) {
    final typeColor = _typeColor(field.type);
    final typeIcon = _typeIcon(field.type);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF111F33),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badge de tipo de campo
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: typeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(typeIcon, size: 11, color: typeColor),
                        const SizedBox(width: 4),
                        Text(
                          field.type.toUpperCase(),
                          style: TextStyle(
                            color: typeColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (field.required)
                    Text(
                      'REQUERIDO',
                      style: TextStyle(
                        color: const Color(0xFFFF6B6B).withValues(alpha: 0.7),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              // Widget del campo
              _buildWidget(field),
              // Texto de ayuda opcional
              if (field.helpText != null) ...[
                const SizedBox(height: 8),
                Text(
                  field.helpText!,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.3),
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF00B4D8), Color(0xFF0077B6)],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00B4D8).withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: _isSubmitting ? null : _submitForm,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.send_rounded, size: 20),
          label: Text(
            _isSubmitting ? 'Procesando...' : 'Enviar Formulario',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────
  Color _typeColor(String type) {
    switch (type) {
      case 'text':     return const Color(0xFF00B4D8);
      case 'select':   return const Color(0xFF7B2FBE);
      case 'photo':    return const Color(0xFFFF9F43);
      case 'signature':return const Color(0xFF4CAF50);
      default:         return const Color(0xFF00B4D8);
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'text':     return Icons.text_fields_rounded;
      case 'select':   return Icons.arrow_drop_down_circle_rounded;
      case 'photo':    return Icons.camera_alt_rounded;
      case 'signature':return Icons.draw_rounded;
      default:         return Icons.input_rounded;
    }
  }
}
