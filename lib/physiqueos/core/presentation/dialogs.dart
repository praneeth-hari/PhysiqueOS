// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// Asks for one line of text. Null when cancelled; never blank, and never a
/// text [isValid] refuses.
Future<String?> askForText(
  BuildContext context, {
  required String title,
  String initial = '',
  String? suffix,
  TextInputType? keyboardType,
  bool Function(String text)? isValid,
}) => showDialog<String>(
  context: context,
  builder: (_) => _TextDialog(
    title: title,
    initial: initial,
    suffix: suffix,
    keyboardType: keyboardType,
    isValid: isValid ?? (_) => true,
  ),
);

class _TextDialog extends StatefulWidget {
  final String title;
  final String initial;
  final String? suffix;
  final TextInputType? keyboardType;
  final bool Function(String text) isValid;

  const _TextDialog({
    required this.title,
    required this.initial,
    required this.suffix,
    required this.keyboardType,
    required this.isValid,
  });

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _text = TextEditingController(text: widget.initial)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initial.length,
    );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _text.text.trim();
    if (text.isNotEmpty && widget.isValid(text)) Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Semantics(
      identifier: 'physique-text-input',
      child: TextField(
        controller: _text,
        autofocus: true,
        maxLength: 80,
        keyboardType: widget.keyboardType,
        decoration: InputDecoration(suffixText: widget.suffix, counterText: ''),
        onSubmitted: (_) => _submit(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(S.of(context).dialogCancelLabel),
      ),
      ListenableBuilder(
        listenable: _text,
        builder: (context, _) {
          final text = _text.text.trim();
          return Semantics(
            identifier: 'physique-text-ok',
            child: TextButton(
              onPressed: text.isNotEmpty && widget.isValid(text)
                  ? _submit
                  : null,
              child: Text(S.of(context).dialogOKLabel),
            ),
          );
        },
      ),
    ],
  );
}

/// Asks before something is deleted, with [extra] below the question.
Future<bool> confirmDelete(
  BuildContext context,
  String question, {
  Widget? extra,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        content: extra == null
            ? Text(question)
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(question), extra],
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(S.of(context).dialogCancelLabel),
          ),
          Semantics(
            identifier: 'physique-confirm-delete',
            child: TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(S.of(context).dialogDeleteLabel),
            ),
          ),
        ],
      ),
    ) ??
    false;

/// Asks before what the user changed on a page is lost.
Future<bool> confirmDiscard(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(S.of(context).discardChangesTitle),
        content: Text(S.of(context).discardChangesContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(S.of(context).dialogCancelLabel),
          ),
          Semantics(
            identifier: 'physique-confirm-discard',
            child: TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(S.of(context).discardChangesConfirmLabel),
            ),
          ),
        ],
      ),
    ) ??
    false;

/// A page that is not left without a question while it [hasChanges].
class AskBeforeLeaving extends StatelessWidget {
  final bool hasChanges;
  final Widget child;

  const AskBeforeLeaving({
    super.key,
    required this.hasChanges,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !hasChanges,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      if (await confirmDiscard(context) && context.mounted) {
        Navigator.pop(context);
      }
    },
    child: child,
  );
}

/// A number as people type it, or null: "72,5" and "72.5" both work.
double? parseNumber(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  return value != null && value.isFinite ? value : null;
}

/// [value] without a needless ".0".
String formatNumber(double value) => value == value.roundToDouble()
    ? value.round().toString()
    : double.parse(value.toStringAsFixed(2)).toString();
