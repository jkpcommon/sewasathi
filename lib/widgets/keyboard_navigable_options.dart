import 'package:flutter/material.dart';

/// Keyboard-navigable options list for [Autocomplete].
///
/// Highlights the currently selected (via arrow keys) option and auto-scrolls
/// to keep it visible. Enter selects, Tab exits — both handled by Flutter's
/// built-in [Autocomplete] when this widget is used inside [optionsViewBuilder].
class KeyboardNavigableOptions extends StatefulWidget {
  const KeyboardNavigableOptions({
    super.key,
    required this.options,
    required this.onSelected,
    this.maxHeight = 240,
    this.maxWidth = 420,
  });

  final Iterable<String> options;
  final void Function(String) onSelected;
  final double maxHeight;
  final double maxWidth;

  @override
  State<KeyboardNavigableOptions> createState() =>
      _KeyboardNavigableOptionsState();
}

class _KeyboardNavigableOptionsState extends State<KeyboardNavigableOptions> {
  final ScrollController _scrollController = ScrollController();
  int _lastHighlighted = -1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final highlighted = AutocompleteHighlightedOption.of(context);
    final optionsList = widget.options.toList();

    if (highlighted != _lastHighlighted) {
      _lastHighlighted = highlighted;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        const itemHeight = 44.0;
        final target = (highlighted * itemHeight).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 80),
          curve: Curves.easeOut,
        );
      });
    }

    return Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: widget.maxHeight,
            maxWidth: widget.maxWidth,
          ),
          child: ListView.builder(
            controller: _scrollController,
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemCount: optionsList.length,
            itemBuilder: (context, index) {
              final option = optionsList[index];
              final isHighlighted = index == highlighted;
              return Container(
                color:
                    isHighlighted
                        ? Theme.of(
                          context,
                        ).colorScheme.primary.withOpacity(0.12)
                        : null,
                child: ListTile(
                  dense: true,
                  title: Text(option),
                  onTap: () => widget.onSelected(option),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
