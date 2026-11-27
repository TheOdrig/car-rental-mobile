import 'package:flutter/material.dart';

abstract final class FieldCopy {
  static const showPassword = 'Show password';
  static const hidePassword = 'Hide password';
}

class AppTextField extends StatefulWidget {
  const AppTextField({
    required this.label,
    required this.controller,
    this.hint,
    this.errorText,
    this.required = false,
    this.enabled = true,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction,
    this.leadingIcon,
    this.obscure = false,
    this.onToggleObscure,
    this.onSubmitted,
    this.live = false,
    this.liveError,
    this.minLines,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? errorText;
  final bool required;
  final bool enabled;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final IconData? leadingIcon;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final ValueChanged<String>? onSubmitted;
  final bool live;
  final String? Function(String text)? liveError;
  final int? minLines;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late String _text;
  bool _edited = false;

  @override
  void initState() {
    super.initState();
    _text = widget.controller.text;
    widget.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
      _text = widget.controller.text;
    }
    if (oldWidget.errorText != widget.errorText || !widget.live) {
      _edited = false;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    super.dispose();
  }

  void _onText() {
    final next = widget.controller.text;
    if (next == _text) return;
    _text = next;
    if (widget.live && widget.liveError != null && !_edited) {
      _edited = true;
    }
    if (_edited) setState(() {});
  }

  String? get _error {
    final live = widget.liveError;
    if (widget.live && _edited && live != null) return live(_text);
    return widget.errorText;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelColor = widget.enabled ? null : scheme.onSurfaceVariant;
    final hasToggle = widget.onToggleObscure != null;
    final animate = !MediaQuery.disableAnimationsOf(context);
    final field = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text.rich(
            TextSpan(
              text: widget.label,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
                color: labelColor,
              ),
              children: [
                if (widget.required)
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: scheme.error),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: widget.label,
          textField: true,
          multiline: widget.minLines != null,
          child: TextField(
            controller: widget.controller,
            enabled: widget.enabled,
            obscureText: widget.obscure,
            minLines: widget.minLines,
            maxLines: widget.minLines == null ? 1 : null,
            textCapitalization: widget.minLines == null
                ? TextCapitalization.none
                : TextCapitalization.sentences,
            keyboardType: widget.minLines == null
                ? widget.keyboardType
                : TextInputType.multiline,
            textInputAction: widget.textInputAction,
            autofillHints: widget.autofillHints,
            onSubmitted: widget.onSubmitted,
            decoration: InputDecoration(
              hintText: widget.hint,
              errorText: _error,
              errorMaxLines: 3,
              alignLabelWithHint: widget.minLines != null,
              filled: !widget.enabled,
              fillColor: scheme.surfaceContainerHighest,
              prefixIcon: widget.leadingIcon == null
                  ? null
                  : Icon(widget.leadingIcon, color: scheme.onSurfaceVariant),
              suffixIcon: hasToggle
                  ? IconButton(
                      onPressed: widget.enabled ? widget.onToggleObscure : null,
                      tooltip: widget.obscure
                          ? FieldCopy.showPassword
                          : FieldCopy.hidePassword,
                      icon: Icon(
                        widget.obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: scheme.onSurfaceVariant,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
    if (!animate) return field;
    return AnimatedSize(
      duration: const Duration(milliseconds: 150),
      alignment: Alignment.topCenter,
      child: field,
    );
  }
}
