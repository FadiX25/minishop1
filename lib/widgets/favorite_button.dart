import 'package:flutter/material.dart';

import '../data/shopping_state.dart';

class FavoriteButton extends StatelessWidget {
  final int productId;
  final bool compact;

  const FavoriteButton({
    super.key,
    required this.productId,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: favoritesStore,
      builder: (context, _) {
        final liked = favoritesStore.contains(productId);
        return IconButton(
          tooltip: liked ? 'Retirer des favoris' : 'Ajouter aux favoris',
          visualDensity: compact
              ? VisualDensity.compact
              : VisualDensity.standard,
          onPressed: () => favoritesStore.toggle(productId),
          icon: Icon(
            liked ? Icons.favorite : Icons.favorite_border_outlined,
            color: liked ? colors.primary : colors.onSurfaceVariant,
          ),
        );
      },
    );
  }
}
