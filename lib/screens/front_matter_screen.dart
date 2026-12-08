import 'package:material_ui/material_ui.dart';

import '../models/bencao_models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';

class FrontMatterScreen extends StatelessWidget {
  const FrontMatterScreen({
    super.key,
    required this.section,
    required this.appState,
  });

  final FrontMatterSection section;
  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final palette = context.palette;
        final scale = appState.textScale;

        return Scaffold(
          appBar: AppBar(title: Text(section.title)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 36),
            children: [
              Text(
                section.title,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: palette.cinnabar,
                ),
              ),
              if (section.subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  section.subtitle,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: palette.inkMuted,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: section.paragraphs.map((p) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SelectableText(
                          p,
                          style: TextStyle(
                            fontSize: 15.5 * scale,
                            height: 1.8,
                            color: palette.inkPrimary,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
