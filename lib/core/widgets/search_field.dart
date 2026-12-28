import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_field.dart';
import 'app_icon.dart';

/// The search box above a list. It asks a moment after the last letter, or at once with the search key.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.onSearch, this.hint = 'رقم الشاصي أو آخر 7 خانات', this.initial = ''});

  final ValueChanged<String> onSearch;
  final String hint;

  /// What to show at first. A new value replaces the text, for example after a scan.
  final String initial;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  static const _border = OutlineInputBorder(borderRadius: BorderRadius.all(AppRadius.card), borderSide: BorderSide(color: AppColors.input));

  late final _text = TextEditingController(text: widget.initial);
  late String _asked = widget.initial;
  Timer? _wait;

  @override
  void didUpdateWidget(SearchField old) {
    super.didUpdateWidget(old);
    if (old.initial == widget.initial || widget.initial == _asked) return;
    _wait?.cancel();
    _asked = widget.initial;
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _text.text = widget.initial : null);
  }

  @override
  void dispose() {
    _wait?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _changed(String _) {
    setState(() {});
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 500), _ask);
  }

  void _ask() {
    _wait?.cancel();
    final text = _text.text.trim();
    if (text == _asked) return;
    _asked = text;
    widget.onSearch(text);
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _text,
        onChanged: _changed,
        onSubmitted: (_) => _ask(),
        textInputAction: TextInputAction.search,
        inputFormatters: [const LatinDigits(), LengthLimitingTextInputFormatter(50)],
        style: AppText.sm,
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: AppText.sm.on(AppColors.faint),
          isDense: true,
          filled: true,
          fillColor: AppColors.card,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          prefixIconConstraints: const BoxConstraints(minWidth: 42, minHeight: 40),
          prefixIcon: const Center(widthFactor: 1, heightFactor: 1, child: AppIconView(AppIcon.search)),
          suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          suffixIcon: _text.text.isEmpty
              ? const SizedBox(width: 12)
              : IconButton(
                  tooltip: 'مسح البحث',
                  onPressed: () {
                    setState(_text.clear);
                    _ask();
                  },
                  icon: const AppIconView(AppIcon.closeX, size: 14, color: AppColors.muted)),
          enabledBorder: _border,
          focusedBorder: _border.copyWith(borderSide: const BorderSide(color: AppColors.highlight, width: 1.5)),
        ),
      );
}
