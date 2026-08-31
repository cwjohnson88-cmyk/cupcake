import 'store.dart';

/// How this install came to have Pro. Persisted, so a returning customer is
/// never asked to buy again.
enum ProSource { none, devOverride, play, license }

/// The single fact the whole app reads through [store]'s `isPro`. Free is a
/// complete product, so the absence of an entitlement is a normal state, never
/// an error.
class Entitlement {
  final ProSource source;
  final String? licenseKey; // desktop licence key, when that is the source
  final String? instanceId; // this machine's activation id, for deactivation
  final DateTime? since;

  bool get isPro => source != ProSource.none;

  const Entitlement._(this.source, this.licenseKey, this.instanceId, this.since);
  const Entitlement.free() : this._(ProSource.none, null, null, null);
  const Entitlement.play({DateTime? since})
      : this._(ProSource.play, null, null, since);
  const Entitlement.license(String key, {String? instanceId, DateTime? since})
      : this._(ProSource.license, key, instanceId, since);
}

/// Every capability that can sit behind the Pro gate. Naming a feature here
/// does NOT gate it; an entry point has to ask, via [locked] or `ensurePro`.
/// Catering (clients, bookings, events, tasting menus) lives in Soufflé, not
/// here.
enum Feature {
  priceBook,
  inventory,
  costingEngine,
  orders,
  production,
}

/// The business layer — the part a person earns with. The lightweight
/// per-recipe "cost & suggested price" in the recipe detail is deliberately NOT
/// here: a hobby baker can still price a single cake without paying.
const Set<Feature> proFeatures = {
  Feature.priceBook,
  Feature.inventory,
  Feature.costingEngine,
  Feature.orders,
  Feature.production,
};

/// True when [f] needs Pro and this install does not have it. Read this at every
/// gated entry point; pair it with a `ProBadge` on visible-but-locked tiles.
bool locked(Feature f) => proFeatures.contains(f) && !store.isPro;
