import 'package:material_ui/material_ui.dart';
import '../../view_models/update_view_model.dart';
import '../app_theme.dart';

class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, required this.updateViewModel});

  final UpdateViewModel updateViewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: updateViewModel,
      builder: (context, _) {
        if (!updateViewModel.shouldShowBanner) {
          return const SizedBox.shrink();
        }

        final c = context.academyColors;
        final cs = Theme.of(context).colorScheme;
        final state = updateViewModel.state;
        final isReady = state == AppUpdateState.restartRequired;
        final isDownloading = state == AppUpdateState.downloading;

        final bgColor = isReady ? c.successContainer : cs.primaryContainer;
        final accentColor = isReady ? c.success : cs.primary;
        final borderColor = accentColor.withValues(alpha: 0.28);

        return RepaintBoundary(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isReady
                            ? Icons.restart_alt_rounded
                            : Icons.system_update_rounded,
                        color: accentColor,
                        size: 19,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isReady
                              ? 'Actualización lista. Cierra y vuelve a abrir la app para aplicarla.'
                              : (isDownloading
                                  ? 'Descargando actualización...'
                                  : 'Nueva actualización disponible'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: accentColor,
                          ),
                        ),
                      ),
                      if (state == AppUpdateState.available) ...[
                        const SizedBox(width: 6),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () => updateViewModel.downloadUpdate(),
                          child: const Text(
                            'Descargar',
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ],
                      if (!isDownloading)
                        IconButton(
                          tooltip: 'Ocultar aviso',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: accentColor,
                          ),
                          onPressed: updateViewModel.dismissBanner,
                        ),
                    ],
                  ),
                  if (isDownloading) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: const LinearProgressIndicator(minHeight: 4),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
