import 'package:flutter/material.dart';

import '../core/citadel_palette.dart';
import '../data/citadel_models.dart';
import '../widgets/citadel_ui_components.dart';

class CitadelGuideView extends StatelessWidget {
  const CitadelGuideView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CitadelPalette.alabasterMarble,
      appBar: AppBar(title: const Text('HOW TO PLAY')),
      body: MarbleBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            // Core Controls Card
            MarbleCard(
              padding: const EdgeInsets.all(18),
              borderColor: CitadelPalette.brassTrim.withOpacity(0.55),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.touch_app_rounded,
                        color: CitadelPalette.royalTeal,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'PRECISION AIM & VOLLEY',
                        style: CitadelPalette.displayFont(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: CitadelPalette.royalTeal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const _BulletTip(
                    number: '1',
                    text:
                        'Drag anywhere on the marble board to align the dotted brass wall-ricochet sightline.',
                  ),
                  const SizedBox(height: 8),
                  const _BulletTip(
                    number: '2',
                    text:
                        'Release to launch your rose-gold pearl sphere volley. Each impact lowers a gemstone tile\'s HP.',
                  ),
                  const SizedBox(height: 8),
                  const _BulletTip(
                    number: '3',
                    text:
                        'Your launch pedestal moves to where the first sphere returns. Do not let any gemstone cross the Citadel Threshold!',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'ARCHITECTURAL GEMSTONES & POWER-UPS',
              style: CitadelPalette.bodyFont(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: CitadelPalette.brassTrim,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 10),

            const _GemGuideTile(
              kind: BrickKind.marbleBlock,
              hp: 14,
              title: 'Sculpted Gemstone Tile',
              description:
                  'Standard numbered ceramic brick. Colors shift from Jade and Sapphire up to Ruby and Royal Teal as HP scales.',
            ),
            const SizedBox(height: 10),
            const _GemGuideTile(
              kind: BrickKind.armoredPillar,
              hp: 28,
              title: 'Gilded Armored Pillar',
              description:
                  'Gold-trimmed fortress masonry with high durability. Ideal target for Solar 2× Strike or Ruby Blasts.',
            ),
            const SizedBox(height: 10),
            const _GemGuideTile(
              kind: BrickKind.jadeOrb,
              hp: 1,
              title: '+1 Jade Sphere Pickup',
              description:
                  'Pass a sphere through this floating jade orb to permanently add +1 sphere to every future volley.',
            ),
            const SizedBox(height: 10),
            const _GemGuideTile(
              kind: BrickKind.prismRow,
              hp: 6,
              title: 'Horizontal Prism Beam',
              description:
                  'Each strike sweeps a luminous emerald beam across the entire row, damaging every tile in its path.',
            ),
            const SizedBox(height: 10),
            const _GemGuideTile(
              kind: BrickKind.prismColumn,
              hp: 6,
              title: 'Vertical Prism Beam',
              description:
                  'Fires an amethyst crystal beam down the entire column on impact, punching deep into fortresses.',
            ),
            const SizedBox(height: 10),
            const _GemGuideTile(
              kind: BrickKind.rubyDetonator,
              hp: 8,
              title: 'Ruby 3×3 Detonator',
              description:
                  'When shattered, triggers a massive 3×3 coral-ruby shockwave that chains into neighboring tiles.',
            ),

            const SizedBox(height: 20),

            Text(
              'TACTICAL HUD RELICS',
              style: CitadelPalette.bodyFont(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: CitadelPalette.brassTrim,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            const MarbleCard(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  _RelicGuideRow(
                    icon: Icons.wb_sunny_rounded,
                    color: CitadelPalette.topazGold,
                    title: 'Solar 2× Strike',
                    detail:
                        'Gilds your spheres for one volley so every hit & prism beam inflicts double damage.',
                  ),
                  Divider(height: 20, color: CitadelPalette.mistDivider),
                  _RelicGuideRow(
                    icon: Icons.grain_rounded,
                    color: CitadelPalette.botanicalJade,
                    title: '+5 Volley Surge',
                    detail:
                        'Adds 5 bonus pearl spheres to the active or upcoming volley for massive combos.',
                  ),
                  Divider(height: 20, color: CitadelPalette.mistDivider),
                  _RelicGuideRow(
                    icon: Icons.bolt_rounded,
                    color: CitadelPalette.coralRuby,
                    title: 'Earth Tremor',
                    detail:
                        'Sends a seismic gold wave across the lowest occupied row to save you from a breach.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BulletTip extends StatelessWidget {
  const _BulletTip({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: CitadelPalette.royalTeal,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            number,
            style: CitadelPalette.bodyFont(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: CitadelPalette.crispIvory,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: CitadelPalette.bodyFont(
              fontSize: 13,
              color: CitadelPalette.charcoalInk,
              height: 1.38,
            ),
          ),
        ),
      ],
    );
  }
}

class _GemGuideTile extends StatelessWidget {
  const _GemGuideTile({
    required this.kind,
    required this.hp,
    required this.title,
    required this.description,
  });

  final BrickKind kind;
  final int hp;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return MarbleCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          MiniGemTilePreview(kind: kind, hp: hp, size: 54),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: CitadelPalette.bodyFont(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: CitadelPalette.charcoalInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: CitadelPalette.bodyFont(
                    fontSize: 12.2,
                    color: CitadelPalette.slateMuted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RelicGuideRow extends StatelessWidget {
  const _RelicGuideRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: CitadelPalette.bodyFont(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                detail,
                style: CitadelPalette.bodyFont(
                  fontSize: 12,
                  color: CitadelPalette.slateMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
