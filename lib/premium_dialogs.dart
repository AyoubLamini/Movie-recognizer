import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const _blue = Color(0xFF2A52BE);
const _slate = Color(0xFF64748B);
const _ink = Color(0xFF0F172A);
const _border = Color(0xFFE2E8F0);

/// Bottom sheet offering the user a choice between watching an ad or
/// subscribing to get more credits. UI only — wiring up the actual
/// reward/purchase logic is left for later.
void showGetCreditsSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(color: _border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Text(
              'Out of Credits ?',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700, color: _ink),
            ),
            const SizedBox(height: 6),
            Text(
              'Get more credits to keep finding movies.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(fontSize: 14, color: _slate),
            ),
            const SizedBox(height: 24),
            _GetCreditsOption(
              icon: Icons.play_circle_fill_rounded,
              iconColor: _blue,
              title: 'Watch an Ad',
              subtitle: '+5 free credits',
              onTap: () {
                Navigator.of(ctx).pop();
                showWatchAdDialog(context);
              },
            ),
            const SizedBox(height: 12),
            _GetCreditsOption(
              icon: Icons.workspace_premium_rounded,
              iconColor: const Color(0xFFCA8A04),
              title: 'Go Premium',
              subtitle: 'Unlock unlimited searches',
              onTap: () {
                Navigator.of(ctx).pop();
                showSubscriptionDialog(context);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class _GetCreditsOption extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _GetCreditsOption({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: _border)),
              child: Icon(icon, color: iconColor, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: GoogleFonts.outfit(fontSize: 13, color: _slate)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _slate),
          ],
        ),
      ),
    );
  }
}

/// Dialog prompting the user to watch a rewarded ad for extra credits.
void showWatchAdDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: _border)),
            child: const Icon(Icons.play_circle_fill_rounded, color: _blue, size: 40),
          ),
          const SizedBox(height: 20),
          Text(
            'Watch an Ad',
            style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700, color: _ink),
          ),
          const SizedBox(height: 8),
          Text(
            'Watch a short video ad and get 5 free credits added to your account instantly.',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(fontSize: 14, color: _slate, height: 1.4),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.bolt, color: Color(0xFFCA8A04), size: 20),
                const SizedBox(width: 6),
                Text('+5 Credits', style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
              ],
            ),
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actions: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: () => Navigator.of(ctx).pop(),
            icon: const Icon(Icons.play_circle_fill_rounded),
            label: Text('Watch Ad', style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _blue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Maybe Later', style: GoogleFonts.outfit(fontSize: 14, color: _slate)),
          ),
        ),
      ],
    ),
  );
}

class _SubscriptionPlan {
  final String label;
  final String price;
  final String period;
  final String credits;
  final String? badge;
  final bool highlighted;

  const _SubscriptionPlan({
    required this.label,
    required this.price,
    required this.period,
    required this.credits,
    this.badge,
    this.highlighted = false,
  });
}

const _plans = [
  _SubscriptionPlan(label: 'Weekly', price: '\$2.99', period: '/week', credits: '50 credits / week'),
  _SubscriptionPlan(
    label: 'Monthly',
    price: '\$7.99',
    period: '/month',
    credits: '250 credits / month',
    badge: 'BEST VALUE',
    highlighted: true,
  ),
  _SubscriptionPlan(label: 'Yearly', price: '\$59.99', period: '/year', credits: 'Unlimited credits'),
];

/// Dialog presenting subscription plan options. UI only — selecting a plan
/// currently just closes the dialog; purchase logic will be added later.
void showSubscriptionDialog(BuildContext context) {
  int selected = 1; // Monthly pre-selected as the recommended plan.

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setDialogState) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: _border)),
                child: const Icon(Icons.workspace_premium_rounded, color: Color(0xFFCA8A04), size: 34),
              ),
              const SizedBox(height: 16),
              Text(
                'Go Premium',
                style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: _ink),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose a plan and unlock more movie searches.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(fontSize: 14, color: _slate),
              ),
              const SizedBox(height: 20),
              for (int i = 0; i < _plans.length; i++) ...[
                _PlanCard(
                  plan: _plans[i],
                  selected: selected == i,
                  onTap: () => setDialogState(() => selected = i),
                ),
                if (i != _plans.length - 1) const SizedBox(height: 12),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    'Subscribe',
                    style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('Not now', style: GoogleFonts.outfit(fontSize: 14, color: _slate)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PlanCard extends StatelessWidget {
  final _SubscriptionPlan plan;
  final bool selected;
  final VoidCallback onTap;

  const _PlanCard({required this.plan, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? _blue.withValues(alpha: 0.06) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? _blue : _border, width: 2),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? _blue : _slate,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(plan.label, style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
                      if (plan.badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: const Color(0xFFCA8A04), borderRadius: BorderRadius.circular(20)),
                          child: Text(
                            plan.badge!,
                            style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(plan.credits, style: GoogleFonts.outfit(fontSize: 12, color: _slate)),
                ],
              ),
            ),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: plan.price,
                    style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, color: _ink),
                  ),
                  TextSpan(
                    text: plan.period,
                    style: GoogleFonts.outfit(fontSize: 12, color: _slate),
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
