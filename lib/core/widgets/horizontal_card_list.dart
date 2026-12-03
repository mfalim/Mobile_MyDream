import 'package:material_ui/material_ui.dart';

/// Baris kartu yang bisa digeser ke samping. Tingginya mengikuti kartu
/// tertinggi, dengan isolasi [RepaintBoundary] di tiap kartu agar scroll
/// vertikal maupun horizontal tidak memicu repaint ulang kartu-kartu di dalamnya.
class HorizontalCardList extends StatelessWidget {
  const HorizontalCardList({required this.children, this.gap = 12, super.key});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++)
            Padding(
              padding:
                  EdgeInsets.only(right: i == children.length - 1 ? 0 : gap),
              child: RepaintBoundary(child: children[i]),
            ),
        ],
      ),
    );
  }
}
