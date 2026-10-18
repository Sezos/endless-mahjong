import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/gen/app_localizations.dart';
import '../app.dart';
import '../../services/app_icon_service.dart';
import '../theme/design.dart';
import 'settings_screen.dart';

/// Premium (decisions D18): what it does in plain words, the store's own price, and Restore beside it.
/// Shown only when the player opens it (Settings, a locked theme); never as a pop-up (D7).
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  /// Screenshot runs (Apple's purchase review screenshot) show the real price without a live store.
  static String? demoPrice;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final shop = s.purchases;
    if (shop != null && shop.premium == null) WidgetsBinding.instance.addPostFrameCallback((_) => shop.retryIfMissing());
    return PaperPage(
      title: l.shopTitle,
      child: ListenableBuilder(
        listenable: Listenable.merge([if (shop != null) shop]),
        builder: (context, _) {
          final owned = s.data.premium;
          final price = shop?.premium?.price ?? demoPrice;
          final accent = accentOf(context);
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.workspace_premium_rounded, color: accent, size: 36),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.shopHeadline, style: Type.title.copyWith(fontSize: 24))),
                ]),
                const SizedBox(height: 14),
                for (final line in [l.shopPremiumLine1, l.shopPremiumLine2, l.shopPremiumLineHint, if (AppIconService.supported) l.shopPremiumLineIcons])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.check_rounded, color: accent, size: 26),
                      const SizedBox(width: 8),
                      Expanded(child: Text(line, style: Type.body)),
                    ]),
                  ),
                const SizedBox(height: 4),
                Text(l.shopPremiumLine3, style: Type.caption),
                const SizedBox(height: 18),
                if (owned)
                  Text(l.shopOwned, style: Type.body.copyWith(fontWeight: FontWeight.w700))
                else if (price == null || (demoPrice == null && (shop == null || !shop.available)))
                  Text(l.shopUnavailable, style: Type.caption)
                else
                  AppButton(l.shopBuy(price),
                      key: const Key('buyPremium'), icon: Icons.lock_open_rounded, onPressed: shop == null ? (demoPrice != null ? () {} : null) : (shop.busy ? null : shop.buyPremium)),
                if (shop != null && shop.failed && !owned) ...[
                  const SizedBox(height: 10),
                  Text(l.shopFailed, style: Type.caption),
                ],
              ]),
            ),
            const SizedBox(height: 16),
            if ((shop != null || demoPrice != null) && !owned)
              AppButton.secondary(l.shopRestore, key: const Key('restore'), icon: Icons.restore_rounded, onPressed: shop?.restore ?? () {}),
            const SizedBox(height: 16),
            Wrap(alignment: WrapAlignment.center, spacing: 16, children: [
              TextButton(onPressed: () => launchUrl(Uri.parse('$siteBase/terms.html')), child: Text(l.settingsTerms)),
              TextButton(onPressed: () => launchUrl(Uri.parse('$siteBase/privacy.html')), child: Text(l.settingsPrivacy)),
            ]),
          ]);
        },
      ),
    );
  }
}
