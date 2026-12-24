import 'package:flutter/material.dart';

import '../theme/kinetix_design_system.dart';

/// Outlined architectural input field with animated Cobalt Electric focus border
/// and subtle Glacier Cyan icon accent.
class KinetixInputField extends StatefulWidget {
  const KinetixInputField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.prefixIcon,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enableVisibilityToggle = false,
    this.onChanged,
    this.onFieldSubmitted,
    this.enabled = true,
    this.maxLines = 1,
    this.autofillHints,
    this.fieldKey,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData prefixIcon;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool enableVisibilityToggle;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final bool enabled;
  final int maxLines;
  final Iterable<String>? autofillHints;
  final Key? fieldKey;

  @override
  State<KinetixInputField> createState() => _KinetixInputFieldState();
}

class _KinetixInputFieldState extends State<KinetixInputField> {
  late final FocusNode _focusNode;
  late bool _isObscured;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _isObscured = widget.obscureText;
    _focusNode = FocusNode()..addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (_isFocused != _focusNode.hasFocus) {
      setState(() => _isFocused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 7),
          child: Text(
            widget.label.toUpperCase(),
            style: KinetixTypography.label(
              11,
              weight: FontWeight.w700,
              color: _isFocused
                  ? KinetixColors.cobaltElectric
                  : KinetixColors.slateMuted,
              letterSpacing: 0.7,
            ),
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: _isFocused
                ? [
                    BoxShadow(
                      color: KinetixColors.cobaltElectric.withOpacity(0.14),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : const [],
          ),
          child: TextFormField(
            key: widget.fieldKey,
            controller: widget.controller,
            focusNode: _focusNode,
            enabled: widget.enabled,
            obscureText: _isObscured,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            maxLines: _isObscured ? 1 : widget.maxLines,
            autofillHints: widget.autofillHints,
            validator: widget.validator,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onFieldSubmitted,
            style: KinetixTypography.body(
              15,
              weight: FontWeight.w500,
              color: KinetixColors.slateInk,
            ),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: KinetixTypography.body(
                14.5,
                color: KinetixColors.slateMuted.withOpacity(0.75),
              ),
              filled: true,
              fillColor: widget.enabled
                  ? (_isFocused
                      ? KinetixColors.pureWhite
                      : KinetixColors.alabasterIce)
                  : KinetixColors.surfaceTint,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
              prefixIcon: Padding(
                padding: const EdgeInsets.only(left: 12, right: 8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _isFocused
                        ? KinetixColors.iceTint
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    widget.prefixIcon,
                    size: 19,
                    color: _isFocused
                        ? KinetixColors.glacierCyan
                        : KinetixColors.slateMuted,
                  ),
                ),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 48,
                minHeight: 38,
              ),
              suffixIcon: widget.enableVisibilityToggle
                  ? IconButton(
                      tooltip: _isObscured ? 'Show password' : 'Hide password',
                      onPressed: () {
                        setState(() => _isObscured = !_isObscured);
                      },
                      icon: Icon(
                        _isObscured
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                        color: _isFocused
                            ? KinetixColors.cobaltElectric
                            : KinetixColors.slateMuted,
                      ),
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: KinetixColors.slateBorder,
                  width: 1.2,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: KinetixColors.slateBorder,
                  width: 1.2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: KinetixColors.cobaltElectric,
                  width: 1.8,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: KinetixColors.crimsonError,
                  width: 1.4,
                ),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: KinetixColors.crimsonError,
                  width: 1.8,
                ),
              ),
              errorStyle: KinetixTypography.body(
                12,
                weight: FontWeight.w500,
                color: KinetixColors.crimsonError,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
