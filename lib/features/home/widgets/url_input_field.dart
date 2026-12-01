import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/glass_decoration.dart';

class UrlInputField extends StatelessWidget {
  const UrlInputField({
    super.key,
    required this.controller,
    required this.onSubmitted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final VoidCallback onSubmitted;
  final bool enabled;

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null && text.isNotEmpty) controller.text = text.trim();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GlassSurface(
      radius: 20,
      padding: const EdgeInsets.only(left: 16, right: 4),
      child: Row(
        children: [
          Icon(Icons.link_rounded, color: c.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              maxLines: 1,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              autocorrect: false,
              enableSuggestions: false,
              onSubmitted: (_) => onSubmitted(),
              style: TextStyle(color: c.textPrimary, fontSize: 16),
              cursorColor: c.accent,
              decoration: InputDecoration(
                hintText: 'https://…',
                hintStyle: TextStyle(color: c.textSecondary),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 18),
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, value, __) => value.text.isEmpty
                ? IconButton(
                    tooltip: 'Paste',
                    onPressed: enabled ? _paste : null,
                    icon: Icon(Icons.content_paste_rounded, color: c.accent),
                  )
                : IconButton(
                    tooltip: 'Clear',
                    onPressed: enabled ? controller.clear : null,
                    icon: Icon(Icons.cancel_rounded, color: c.textSecondary),
                  ),
          ),
        ],
      ),
    );
  }
}
