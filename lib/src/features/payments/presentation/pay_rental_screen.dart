import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_format.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/pay_rental_view_state.dart';
import 'package:car_rental_mobile/src/features/payments/presentation/payments_copy.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_format.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rental_widgets.dart';
import 'package:car_rental_mobile/src/features/rentals/presentation/rentals_copy.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class PayRentalScreen extends StatelessWidget {
  const PayRentalScreen({
    required this.state,
    required this.onBack,
    required this.onPay,
    required this.onTryAgain,
    required this.onRefreshStatus,
    required this.onViewRental,
    required this.onMyRentals,
    super.key,
  });

  final PayRentalViewState state;
  final VoidCallback onBack;
  final VoidCallback onPay;
  final VoidCallback onTryAgain;
  final VoidCallback onRefreshStatus;
  final VoidCallback onViewRental;
  final VoidCallback onMyRentals;

  bool get _showDemo => switch (state.phase) {
    PayRentalPhase.preparing ||
    PayRentalPhase.ready ||
    PayRentalPhase.failed ||
    PayRentalPhase.attemptCancelled => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: onBack),
        title: const Text(PaymentsCopy.screenTitle),
        backgroundColor: Theme.of(context).colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (_showDemo) ...[const DemoNotice(), const SizedBox(height: 16)],
          SectionCard(
            title: PaymentsCopy.heading(rentalReference(state.rentalId)),
            children: [_content()],
          ),
        ],
      ),
    );
  }

  Widget _content() {
    return switch (state.phase) {
      PayRentalPhase.preparing => const _Busy(text: PaymentsCopy.preparing),
      PayRentalPhase.processing => const _Busy(text: PaymentsCopy.authorizing),
      PayRentalPhase.ready => _Ready(screen: this),
      PayRentalPhase.confirming => _Confirming(
        title: PaymentsCopy.confirmingTitle,
        message: PaymentsCopy.confirmingMessage,
        onRefresh: onRefreshStatus,
        onViewRental: onViewRental,
      ),
      PayRentalPhase.statusUnreachable => _Confirming(
        title: PaymentsCopy.unavailableTitle,
        message: PaymentsCopy.unavailableMessage,
        extra: PaymentsProposedCopy.statusUnreachable,
        onRefresh: onRefreshStatus,
        onViewRental: onViewRental,
      ),
      PayRentalPhase.authorized => _Outcome(
        icon: Icons.check_circle_outline,
        tone: _Tone.success,
        title: PaymentsCopy.authorizedTitle,
        message: PaymentsCopy.authorizedMessage,
        footer: const _Consent(),
        actions: [_viewRental()],
      ),
      PayRentalPhase.failed => _Outcome(
        icon: Icons.error_outline,
        tone: _Tone.danger,
        title: PaymentsCopy.failedTitle,
        message: state.failureReason ?? PaymentsCopy.declinedFallback,
        actions: [
          FilledButton(
            onPressed: onTryAgain,
            child: const Text(PaymentsCopy.tryAgain),
          ),
          _viewRental(),
        ],
      ),
      PayRentalPhase.attemptCancelled => _Outcome(
        icon: Icons.info_outline,
        tone: _Tone.neutral,
        title: PaymentsCopy.attemptCancelledTitle,
        message: PaymentsCopy.attemptCancelledMessage,
        actions: [
          FilledButton(
            onPressed: onTryAgain,
            child: const Text(PaymentsCopy.payAgain),
          ),
          _viewRental(),
        ],
      ),
      PayRentalPhase.blocked => _blocked(),
    };
  }

  Widget _viewRental() {
    return OutlinedButton(
      onPressed: onViewRental,
      child: const Text(PaymentsCopy.viewRental),
    );
  }

  Widget _blocked() {
    final block = state.block ?? PayRentalBlock.unavailable;
    final opens = state.opensOn;
    final seconds = state.retryAfterSeconds;
    final (icon, tone, title, message) = switch (block) {
      PayRentalBlock.windowNotOpen => (
        Icons.schedule,
        _Tone.neutral,
        PaymentsCopy.windowNotOpenTitle,
        opens == null
            ? PaymentsCopy.windowNotOpenMessage
            : PaymentsCopy.windowOpensOn(formatDate(opens)),
      ),
      PayRentalBlock.deadlinePassed => (
        Icons.timer_off_outlined,
        _Tone.warning,
        PaymentsCopy.deadlineTitle,
        PaymentsCopy.deadlineMessage,
      ),
      PayRentalBlock.notConfirmed => (
        Icons.hourglass_empty,
        _Tone.warning,
        PaymentsCopy.notConfirmedTitle,
        PaymentsCopy.notConfirmedMessage,
      ),
      PayRentalBlock.alreadyPaid => (
        Icons.check_circle_outline,
        _Tone.success,
        PaymentsCopy.settledTitle,
        PaymentsCopy.settledMessage,
      ),
      PayRentalBlock.rentalCancelled => (
        Icons.cancel_outlined,
        _Tone.danger,
        PaymentsCopy.rentalCancelledTitle,
        PaymentsCopy.rentalCancelledMessage,
      ),
      PayRentalBlock.notFound => (
        Icons.help_outline,
        _Tone.neutral,
        PaymentsCopy.notFoundTitle,
        PaymentsCopy.notFoundMessage,
      ),
      PayRentalBlock.unavailable => (
        Icons.cloud_off_outlined,
        _Tone.danger,
        PaymentsCopy.unavailableTitle,
        PaymentsCopy.unavailableMessage,
      ),
      PayRentalBlock.configMissing => (
        Icons.settings_outlined,
        _Tone.warning,
        PaymentsCopy.configMissingTitle,
        PaymentsCopy.configMissingMessage,
      ),
      PayRentalBlock.rateLimited => (
        Icons.speed,
        _Tone.warning,
        PaymentsCopy.unavailableTitle,
        seconds == null || seconds <= 0
            ? RentalsCopy.rateLimitedGeneric
            : RentalsCopy.rateLimited(seconds),
      ),
    };
    final retry =
        block == PayRentalBlock.unavailable ||
        block == PayRentalBlock.rateLimited;
    return _Outcome(
      icon: icon,
      tone: tone,
      title: title,
      message: message,
      actions: [
        if (retry)
          FilledButton(
            onPressed: onTryAgain,
            child: const Text(PaymentsCopy.tryAgain),
          ),
        if (block == PayRentalBlock.notFound)
          FilledButton(
            onPressed: onMyRentals,
            child: const Text(PaymentsCopy.myRentals),
          )
        else if (retry)
          _viewRental()
        else
          FilledButton(
            onPressed: onViewRental,
            child: const Text(PaymentsCopy.viewRental),
          ),
      ],
    );
  }
}

enum _Tone { neutral, success, warning, danger }

class DemoNotice extends StatelessWidget {
  const DemoNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final color = tokens.warningSubtleForeground;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.warningSubtle,
        border: Border.all(color: color.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(tokens.radiusLg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.science_outlined, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(color: color),
                children: const [
                  TextSpan(
                    text: PaymentsCopy.demoLead,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: PaymentsCopy.demoTail),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Busy extends StatelessWidget {
  const _Busy({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _Ready extends StatelessWidget {
  const _Ready({required this.screen});

  final PayRentalScreen screen;

  @override
  Widget build(BuildContext context) {
    final state = screen.state;
    final scheme = Theme.of(context).colorScheme;
    final amount = formatMoney(state.amount ?? 0, state.currency ?? 'USD');
    final payBy = state.payBy;
    final error = state.inlineError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Text(
                PaymentsCopy.amountToAuthorize,
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                amount,
                textAlign: TextAlign.end,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        if (payBy != null) ...[
          const SizedBox(height: 4),
          Text(
            RentalsCopy.payBy(formatDateTime(payBy)),
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
        if (state.sheetDismissed) ...[
          const SizedBox(height: 12),
          Text(
            PaymentsProposedCopy.sheetDismissed,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(error, style: TextStyle(color: scheme.error)),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: state.sheetOpen ? null : screen.onPay,
          child: Text(
            state.sheetOpen
                ? PaymentsCopy.processingButton
                : PaymentsCopy.pay(amount),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 12),
        const _Consent(),
      ],
    );
  }
}

class _Consent extends StatelessWidget {
  const _Consent();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        PaymentsCopy.offSessionNotice,
        style: TextStyle(color: scheme.onSurfaceVariant),
      ),
    );
  }
}

class _Confirming extends StatelessWidget {
  const _Confirming({
    required this.title,
    required this.message,
    required this.onRefresh,
    required this.onViewRental,
    this.extra,
  });

  final String title;
  final String message;
  final String? extra;
  final VoidCallback onRefresh;
  final VoidCallback onViewRental;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          container: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(message, style: TextStyle(color: scheme.onSurfaceVariant)),
              if (extra != null) ...[
                const SizedBox(height: 8),
                Text(extra!, style: TextStyle(color: scheme.onSurfaceVariant)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: onRefresh,
          child: const Text(PaymentsCopy.refreshStatus),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: onViewRental,
          child: const Text(PaymentsCopy.viewRental),
        ),
      ],
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome({
    required this.icon,
    required this.tone,
    required this.title,
    required this.message,
    required this.actions,
    this.footer,
  });

  final IconData icon;
  final _Tone tone;
  final String title;
  final String message;
  final List<Widget> actions;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final color = switch (tone) {
      _Tone.neutral => scheme.onSurfaceVariant,
      _Tone.success => tokens.successSubtleForeground,
      _Tone.warning => tokens.warningSubtleForeground,
      _Tone.danger => scheme.error,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          container: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (footer != null) ...[const SizedBox(height: 16), footer!],
        const SizedBox(height: 16),
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          actions[i],
        ],
      ],
    );
  }
}
