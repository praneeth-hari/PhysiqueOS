// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Lets the user drag [items] into another order. Null when cancelled.
Future<List<T>?> changeOrder<T>(
  BuildContext context,
  List<T> items, {
  required String Function(T item) labelOf,
}) => showModalBottomSheet<List<T>>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _ChangeOrder(items: items, labelOf: labelOf),
);

class _ChangeOrder<T> extends StatefulWidget {
  final List<T> items;
  final String Function(T item) labelOf;

  const _ChangeOrder({required this.items, required this.labelOf});

  @override
  State<_ChangeOrder<T>> createState() => _ChangeOrderState<T>();
}

class _ChangeOrderState<T> extends State<_ChangeOrder<T>> {
  late final _items = [
    for (final item in widget.items) (key: UniqueKey(), item: item),
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.spacing16,
            Dimens.spacing16,
            Dimens.spacing8,
            Dimens.spacing4,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  physiqueStringsOf(context).changeOrder,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Semantics(
                identifier: 'change-order-save',
                child: TextButton(
                  onPressed: () => Navigator.pop(context, [
                    for (final entry in _items) entry.item,
                  ]),
                  child: Text(S.of(context).buttonSaveLabel),
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: ReorderableListView.builder(
            shrinkWrap: true,
            buildDefaultDragHandles: false,
            itemCount: _items.length,
            onReorderItem: (from, to) =>
                setState(() => _items.insert(to, _items.removeAt(from))),
            itemBuilder: (context, index) => ReorderableDragStartListener(
              key: _items[index].key,
              index: index,
              child: ListTile(
                leading: Text('${index + 1}'),
                title: Text(
                  widget.labelOf(_items[index].item),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.drag_handle_rounded),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
