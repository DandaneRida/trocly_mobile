import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Barre de réponses rapides bilingue FR/AR affichée au-dessus du compositeur.
class ChatQuickRepliesBar extends StatelessWidget {
  final ValueChanged<String> onSelect;

  const ChatQuickRepliesBar({Key? key, required this.onSelect}) : super(key: key);

  static const List<String> _phraseKeys = [
    'chat_quick_reply_1',
    'chat_quick_reply_2',
    'chat_quick_reply_3',
    'chat_quick_reply_4',
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: _phraseKeys.map((key) {
          final phrase = key.tr;
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 8, bottom: 4),
            child: Semantics(
              button: true,
              label: phrase,
              child: ActionChip(
                label: Text(
                  phrase,
                  style: AppTypography.sans(
                    size: 11.5,
                    color: AppColors.inkOf(context),
                  ),
                ),
                backgroundColor: AppColors.surfaceOf(context),
                side: BorderSide(color: AppColors.lineOf(context)),
                onPressed: () => onSelect(phrase),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
