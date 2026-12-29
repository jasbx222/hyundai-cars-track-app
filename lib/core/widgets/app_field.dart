import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format/format.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

/// The text field of the design: the label sits on the border.
class AppField extends StatefulWidget {
  const AppField({
    super.key,
    this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.icon,
    this.onIcon,
    this.iconLabel,
    this.error,
    this.validator,
    this.readOnly = false,
    this.obscure = false,
    this.ltr = false,
    this.lines = 1,
    this.keyboard,
    this.action = TextInputAction.next,
    this.formatters = const [],
    this.autofill,
    this.maxLength,
    this.onTap,
    this.onChanged,
    this.onSubmitted,
  });

  /// Without a label, give a [hint] that says what to write.
  final String? label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final AppIcon? icon;
  final VoidCallback? onIcon;
  final String? iconLabel;

  /// A message from the server for this field.
  final String? error;
  final String? Function(String value)? validator;
  final bool readOnly;
  final bool obscure;
  final bool ltr;
  final int lines;
  final TextInputType? keyboard;
  final TextInputAction action;
  final List<TextInputFormatter> formatters;
  final Iterable<String>? autofill;
  final int? maxLength;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// In a field written from left to right, a tap on the empty part beside a number lands before its first digit.
  /// The first tap goes to the end instead, as it does in an Arabic field.
  void _toEnd() {
    final controller = widget.controller;
    if (!widget.ltr || controller == null || _focus.hasFocus || controller.selection != const TextSelection.collapsed(offset: 0)) return;
    controller.selection = TextSelection.collapsed(offset: controller.text.length);
  }

  static OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(borderRadius: const BorderRadius.all(AppRadius.card), borderSide: BorderSide(color: color, width: width), gapPadding: 0);

  @override
  Widget build(BuildContext context) {
    final icon = widget.icon;
    // The label stands above the box, so the box starts lower.
    final label = widget.label;
    final field = TextFormField(
      controller: widget.controller,
      initialValue: widget.initialValue,
      readOnly: widget.readOnly || widget.onTap != null,
      focusNode: _focus,
      onTap: widget.onTap ?? _toEnd,
      obscureText: widget.obscure,
      maxLines: widget.lines,
      minLines: widget.lines,
      keyboardType: widget.keyboard,
      textInputAction: widget.lines > 1 ? TextInputAction.newline : widget.action,
      autofillHints: widget.autofill,
      inputFormatters: [
        if (widget.controller is! DinarsController) const LatinDigits(),
        ...widget.formatters,
        if (widget.maxLength != null) LengthLimitingTextInputFormatter(widget.maxLength),
      ],
      validator: widget.validator == null ? null : (value) => widget.validator!((value ?? '').trim()),
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      textDirection: widget.ltr ? TextDirection.ltr : null,
      textAlign: widget.ltr ? TextAlign.right : TextAlign.start,
      style: AppText.sm,
      decoration: InputDecoration(
        // A label on the border is drawn at three quarters of its size.
        label: label == null
            ? null
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 4 / 0.75),
                color: AppColors.card,
                child: Text(label, style: AppText.caption.copyWith(fontSize: 12 / 0.75)),
              ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hint: widget.hint == null ? null : FieldHint(widget.hint!),
        errorText: widget.error,
        errorMaxLines: 3,
        errorStyle: AppText.caption.on(AppColors.danger),
        filled: true,
        fillColor: widget.readOnly ? AppColors.inset : AppColors.card,
        isDense: true,
        contentPadding: widget.lines > 1
            ? EdgeInsetsDirectional.fromSTEB(13 - FieldHint.caret, 13, 13, widget.lines == 2 ? 17 : 20)
            : const EdgeInsetsDirectional.fromSTEB(13 - FieldHint.caret, 11.5, 13, 11.5),
        suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        suffixIcon: icon == null
            ? null
            : widget.onIcon == null
                ? Center(widthFactor: 1, heightFactor: 1, child: AppIconView(icon))
                : IconButton(onPressed: widget.onIcon, tooltip: widget.iconLabel, icon: AppIconView(icon)),
        enabledBorder: _border(widget.readOnly ? AppColors.rim : AppColors.input),
        focusedBorder: _border(widget.readOnly ? AppColors.rim : AppColors.highlight, widget.readOnly ? 1 : 1.5),
        errorBorder: _border(AppColors.danger),
        focusedErrorBorder: _border(AppColors.danger, 1.5),
      ),
    );
    return label == null ? field : Padding(padding: const EdgeInsets.only(top: 8), child: field);
  }
}

/// The hint of a field, at the place where the text will be.
class FieldHint extends StatelessWidget {
  const FieldHint(this.text, {super.key});

  /// A field keeps this much free for its cursor, which moves Arabic text away from the edge.
  static const caret = 3.0;

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(start: caret),
        child: Text(text, style: AppText.sm.on(AppColors.faint), maxLines: 1, overflow: TextOverflow.ellipsis),
      );
}

/// Turns ٠-٩ into 0-9 while typing.
class LatinDigits extends TextInputFormatter {
  const LatinDigits();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) => newValue.copyWith(text: latinDigits(newValue.text));
}

/// A whole number that is shown as 31,000,000 while its text stays 31000000.
///
/// The commas are only painted. Writing them into the text while a person types fast loses digits: the keyboard
/// sends the next digit before it hears about the comma. For the same reason ٠-٩ stay in the text as they were typed.
class DinarsController extends TextEditingController {
  DinarsController([num? amount]) : super(text: amount?.toStringAsFixed(0));

  int? get amount => int.tryParse(latinDigits(text));

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final digits = latinDigits(text);
    bool endsGroup(int index) => index < digits.length - 1 && (digits.length - 1 - index) % 3 == 0;
    return TextSpan(style: style, children: [
      for (var i = 0; i < digits.length; i++) endsGroup(i) ? _GroupEnd(digits[i], style) : TextSpan(text: digits[i]),
    ]);
  }
}

/// The last digit of a group with its comma, in the place of one character, so the cursor still counts in digits.
class _GroupEnd extends WidgetSpan {
  _GroupEnd(this.digit, TextStyle? style)
      : super(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          // The field already scales what stands inside its text.
          child: ExcludeSemantics(child: Text('$digit,', style: style, textDirection: TextDirection.ltr, textScaler: TextScaler.noScaling)),
        );

  final String digit;

  @override
  void computeSemanticsInformation(List<InlineSpanSemanticsInformation> collector) => collector.add(InlineSpanSemanticsInformation(digit));
}

/// An [AppField] for an amount or a counter.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.maxDigits = 12,
    this.action = TextInputAction.next,
    this.validator,
    this.onChanged,
  });

  final String label;
  final DinarsController controller;
  final String? hint;
  final int maxDigits;
  final TextInputAction action;
  final String? Function(int? amount)? validator;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => AppField(
        label: label,
        controller: controller,
        hint: hint,
        ltr: true,
        keyboard: TextInputType.number,
        action: action,
        formatters: [FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩]')), LengthLimitingTextInputFormatter(maxDigits)],
        validator: validator == null ? null : (_) => validator!(controller.amount),
        onChanged: onChanged == null ? null : (_) => onChanged!(),
      );
}
