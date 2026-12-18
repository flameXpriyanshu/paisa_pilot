import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';

/// "Or type a command": for a noisy room, a phone without speech, or a
/// denied microphone. Same commands as speaking.
class CommandTextField extends StatefulWidget {
  const CommandTextField({
    super.key,
    required this.onSubmit,
    required this.enabled,
  });

  final ValueChanged<String> onSubmit;
  final bool enabled;

  @override
  State<CommandTextField> createState() => _CommandTextFieldState();
}

class _CommandTextFieldState extends State<CommandTextField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty || !widget.enabled) return;
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    final pill = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Corners.pill),
      borderSide: BorderSide(color: context.colors.outlineVariant),
    );
    return TextField(
      controller: _controller,
      enabled: widget.enabled,
      maxLength: 300, // the server's limit for /command
      textInputAction: TextInputAction.go,
      textCapitalization: TextCapitalization.sentences,
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        hintText: Strings.commandTypeHint,
        counterText: '',
        prefixIcon: const Icon(Icons.keyboard_alt_outlined),
        border: pill,
        enabledBorder: pill,
        disabledBorder: pill,
        focusedBorder: pill.copyWith(
          borderSide: BorderSide(color: context.colors.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: Gap.sm),
        suffixIcon: Padding(
          padding: const EdgeInsets.all(Gap.xs + 2),
          child: _GoButton(onPressed: widget.enabled ? _submit : null),
        ),
      ),
    );
  }
}

/// A round AI-gradient arrow, like Send in the Add sheet.
class _GoButton extends StatelessWidget {
  const _GoButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: Strings.send,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          width: 40,
          height: 40,
          decoration: const ShapeDecoration(
            shape: CircleBorder(),
            gradient: AppColors.aiGradient,
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: const Icon(
              Icons.arrow_upward_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}
