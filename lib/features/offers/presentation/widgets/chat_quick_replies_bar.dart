import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Barre de réponses rapides affichée au-dessus du compositeur de chat.
class ChatQuickRepliesBar extends StatelessWidget {
  final ValueChanged<String> onSelect;

  const ChatQuickRepliesBar({Key? key, required this.onSelect}) : super(key: key);

  static const List<String> phrases = [
    'Toujours disponible ?',
    'D\'accord pour l\'échange !',
    'Soulte possible ?',
    'On se retrouve à…',
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: phrases.map((phrase) {
          return Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 4),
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
