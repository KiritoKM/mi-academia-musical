import 'package:material_ui/material_ui.dart';
import '../app_theme.dart';

bool isNequiMethod(String method) => method.toLowerCase().contains('nequi');

class WhatsAppBrandIcon extends StatelessWidget {
  const WhatsAppBrandIcon({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/whatsapp_icon.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder:
          (_, _, _) => Icon(
            Icons.chat_rounded,
            size: size,
            color: context.academyColors.whatsapp,
          ),
    );
  }
}

class NequiBrandIcon extends StatelessWidget {
  const NequiBrandIcon({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.24),
        border: Border.all(
          color: context.academyColors.borderSubtle,
          width: 0.6,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/nequi_icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder:
            (_, _, _) => Icon(
              Icons.account_balance_wallet_rounded,
              size: size * 0.85,
              color: const Color(0xFFDA0081),
            ),
      ),
    );
  }
}
