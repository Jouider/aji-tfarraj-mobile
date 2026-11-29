import 'package:flutter/widgets.dart';

/// Ferme le clavier quand on touche l'écran en dehors d'un champ.
///
/// Posé une fois autour de toute l'app (`MaterialApp.builder`). Sur iPhone,
/// le pavé numérique et le pavé téléphone n'ont pas de touche pour se fermer :
/// sans ça, un montant ou un numéro tapé laisse le clavier ouvert sur le
/// reste de l'écran.
///
/// Un bouton, une case ou le champ lui-même gagnent toujours le toucher
/// (le plus profond l'emporte) : seul un appui dans le vide ferme le clavier.
class KeyboardDismissOnTap extends StatelessWidget {
  const KeyboardDismissOnTap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: child,
      );
}
